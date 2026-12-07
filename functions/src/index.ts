import { getAuth } from "firebase-admin/auth";
import { initializeApp } from "firebase-admin/app";
import {
  getFirestore,
  FieldValue,
  Timestamp,
} from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { logger } from "firebase-functions";
import { HttpsError, onCall } from "firebase-functions/v2/https";

initializeApp();

const region = "us-central1";
const allowedRoles = new Set(["alumno", "tutor", "ambos"]);
const allowedReportReasons = new Set([
  "inactive",
  "terms_violation",
  "other",
]);
const sessionDurationMillis = 60 * 60 * 1000;

function requireAdmin(uid: string | undefined, adminClaim: unknown): string {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Debes iniciar sesión.");
  }
  if (adminClaim !== true) {
    throw new HttpsError("permission-denied", "Se requiere un administrador.");
  }
  return uid;
}

function requireText(
  value: unknown,
  field: string,
  minimumLength: number,
  maximumLength: number,
): string {
  if (
    typeof value !== "string" ||
    value.trim().length < minimumLength ||
    value.trim().length > maximumLength
  ) {
    throw new HttpsError("invalid-argument", `${field} no es válido.`);
  }
  return value.trim();
}

function requireInteger(
  value: unknown,
  field: string,
  minimum: number,
  maximum: number,
): number {
  if (
    typeof value !== "number" ||
    !Number.isInteger(value) ||
    value < minimum ||
    value > maximum
  ) {
    throw new HttpsError("invalid-argument", `${field} no es válido.`);
  }
  return value;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isActiveProfile(
  profile: FirebaseFirestore.DocumentData | undefined,
): profile is FirebaseFirestore.DocumentData {
  return profile !== undefined &&
    (profile.estado === undefined || profile.estado === "activo");
}

function isAvailableAt(
  availability: unknown,
  weekday: number,
  startMinute: number,
): boolean {
  return Array.isArray(availability) && availability.some((entry) => {
    if (!isRecord(entry)) return false;
    const day = entry.weekday;
    const start = entry.startMinute;
    const end = entry.endMinute;
    return typeof day === "number" &&
      typeof start === "number" &&
      typeof end === "number" &&
      day === weekday &&
      start <= startMinute &&
      startMinute + 60 <= end;
  });
}

function tutorLocalParts(
  epochMillis: number,
  timezoneOffsetMinutes: number,
): { weekday: number; minute: number } {
  const localTime = new Date(epochMillis + timezoneOffsetMinutes * 60_000);
  return {
    weekday: localTime.getUTCDay() || 7,
    minute: localTime.getUTCHours() * 60 + localTime.getUTCMinutes(),
  };
}

function timeFrom(data: Record<string, unknown>, key: string): number {
  const value = data[key];
  if (!(value instanceof Timestamp)) {
    throw new HttpsError("failed-precondition", "La fecha de la tutoría no es válida.");
  }
  return value.toMillis();
}

function requestHasOverlap(
  data: Record<string, unknown>,
  startMillis: number,
  endMillis: number,
): boolean {
  const overlaps = (start: number, end: number) =>
    start < endMillis && end > startMillis;

  const status = data.status;
  if (
    status === "pending" ||
    status === "confirmed" ||
    status === "reschedule_pending"
  ) {
    if (
      overlaps(
        timeFrom(data, "startsAt"),
        timeFrom(data, "endsAt"),
      )
    ) {
      return true;
    }
  }

  if (status === "reschedule_pending" && data.proposedStartsAt instanceof Timestamp) {
    const proposedStart = data.proposedStartsAt.toMillis();
    return overlaps(proposedStart, proposedStart + sessionDurationMillis);
  }
  return false;
}

async function assertNoTutorConflict(
  transaction: FirebaseFirestore.Transaction,
  requestCollection: FirebaseFirestore.CollectionReference,
  tutorUid: string,
  startMillis: number,
  endMillis: number,
  excludedRequestId?: string,
): Promise<void> {
  const existing = await transaction.get(
    requestCollection.where("tutorUid", "==", tutorUid),
  );
  const conflict = existing.docs.some((document) =>
    document.id !== excludedRequestId &&
    requestHasOverlap(document.data(), startMillis, endMillis)
  );
  if (conflict) {
    throw new HttpsError(
      "failed-precondition",
      "Ese horario ya tiene una solicitud o tutoría activa.",
    );
  }
}

async function removeAccountSchedulingData(
  db: FirebaseFirestore.Firestore,
  userUid: string,
): Promise<void> {
  const [offerings, tutorRequests, studentRequests] = await Promise.all([
    db.collection("tutorOfferings").where("tutorUid", "==", userUid).get(),
    db.collection("tutoringRequests").where("tutorUid", "==", userUid).get(),
    db.collection("tutoringRequests").where("studentUid", "==", userUid).get(),
  ]);
  const requestRefs = new Map<string, FirebaseFirestore.DocumentReference>();
  for (const request of [...tutorRequests.docs, ...studentRequests.docs]) {
    requestRefs.set(request.ref.path, request.ref);
  }
  const refs = [
    ...offerings.docs.map((document) => document.ref),
    ...requestRefs.values(),
  ];

  for (let index = 0; index < refs.length; index += 450) {
    const batch = db.batch();
    for (const ref of refs.slice(index, index + 450)) {
      batch.delete(ref);
    }
    await batch.commit();
  }
}

export const createUserAccount = onCall({ region }, async (request) => {
  requireAdmin(request.auth?.uid, request.auth?.token.admin);

  const name = requireText(request.data?.name, "El nombre", 2, 100);
  const email = requireText(request.data?.email, "El correo", 5, 254)
    .toLowerCase();
  const role = requireText(request.data?.role, "El rol", 1, 20).toLowerCase();

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpsError("invalid-argument", "El correo no es válido.");
  }
  if (!email.endsWith("@upmh.edu.mx")) {
    throw new HttpsError(
      "invalid-argument",
      "La cuenta requiere un correo @upmh.edu.mx.",
    );
  }
  if (!allowedRoles.has(role)) {
    throw new HttpsError("invalid-argument", "El rol seleccionado no es válido.");
  }

  let createdUid: string | undefined;
  try {
    const user = await getAuth().createUser({
      email,
      displayName: name,
    });
    createdUid = user.uid;

    await getFirestore().collection("user").doc(user.uid).set({
      correo: user.email,
      creadoEn: FieldValue.serverTimestamp(),
      estado: "activo",
      fotoUrl: null,
      nombreCompleto: name,
      rol: role,
    });

    return { uid: user.uid };
  } catch (error) {
    if (createdUid) {
      try {
        await getAuth().deleteUser(createdUid);
      } catch (rollbackError) {
        logger.error("Could not roll back an incomplete user creation", {
          createdUid,
          rollbackError,
        });
      }
    }
    if (
      typeof error === "object" &&
      error !== null &&
      "code" in error &&
      error.code === "auth/email-already-exists"
    ) {
      throw new HttpsError("already-exists", "Ese correo ya tiene una cuenta.");
    }
    logger.error("Could not create an account from the admin panel", error);
    throw new HttpsError("internal", "No se pudo crear la cuenta.");
  }
});

export const updateUserRole = onCall({ region }, async (request) => {
  requireAdmin(request.auth?.uid, request.auth?.token.admin);

  const targetUid = requireText(request.data?.targetUid, "El usuario", 1, 128);
  const role = requireText(request.data?.role, "El rol", 1, 20).toLowerCase();
  if (!allowedRoles.has(role)) {
    throw new HttpsError("invalid-argument", "El rol seleccionado no es válido.");
  }

  try {
    await getAuth().getUser(targetUid);
    await getFirestore().collection("user").doc(targetUid).update({ rol: role });
    return { uid: targetUid, role };
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    logger.error("Could not update a user's role", { targetUid, error });
    throw new HttpsError("internal", "No se pudo actualizar el rol.");
  }
});

export const reportAccount = onCall({ region }, async (request) => {
  const adminUid = requireAdmin(
    request.auth?.uid,
    request.auth?.token.admin,
  );
  const targetUid = requireText(request.data?.targetUid, "El usuario", 1, 128);
  const reason = requireText(request.data?.reason, "El motivo", 1, 40);
  const details = request.data?.details === undefined
    ? ""
    : requireText(request.data.details, "Los detalles", 0, 500);

  if (targetUid === adminUid) {
    throw new HttpsError("failed-precondition", "No puedes reportar tu cuenta.");
  }
  if (!allowedReportReasons.has(reason)) {
    throw new HttpsError("invalid-argument", "El motivo del reporte no es válido.");
  }

  try {
    const [target, profile] = await Promise.all([
      getAuth().getUser(targetUid),
      getFirestore().collection("user").doc(targetUid).get(),
    ]);
    if (target.customClaims?.admin === true) {
      throw new HttpsError(
        "failed-precondition",
        "No se pueden reportar cuentas administradoras.",
      );
    }

    const profileData = profile.data();
    const report = await getFirestore().collection("userReports").add({
      createdAt: FieldValue.serverTimestamp(),
      details,
      reason,
      reportedBy: adminUid,
      reportedUid: targetUid,
      targetEmail: target.email ?? profileData?.correo ?? "",
      targetName: profileData?.nombreCompleto ?? target.displayName ?? "",
      status: "open",
    });

    return { reportId: report.id };
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    logger.error("Could not create an account report", { targetUid, error });
    throw new HttpsError("internal", "No se pudo registrar el reporte.");
  }
});

export const deleteUserAccount = onCall({ region }, async (request) => {
  const adminUid = requireAdmin(
    request.auth?.uid,
    request.auth?.token.admin,
  );
  const targetUid = requireText(request.data?.targetUid, "El usuario", 1, 128);

  if (targetUid === adminUid) {
    throw new HttpsError(
      "failed-precondition",
      "No puedes eliminar la cuenta administradora con la que iniciaste sesión.",
    );
  }

  try {
    let accountExists = true;
    try {
      const target = await getAuth().getUser(targetUid);
      if (target.customClaims?.admin === true) {
        throw new HttpsError(
          "failed-precondition",
          "No se pueden eliminar cuentas administradoras.",
        );
      }
    } catch (error) {
      if (error instanceof HttpsError) throw error;
      if (
        typeof error === "object" &&
        error !== null &&
        "code" in error &&
        error.code === "auth/user-not-found"
      ) {
        accountExists = false;
      } else {
        throw error;
      }
    }

    if (accountExists) {
      await getAuth().deleteUser(targetUid);
    }

    const db = getFirestore();
    const reports = await db
      .collection("userReports")
      .where("reportedUid", "==", targetUid)
      .get();
    for (const report of reports.docs) {
      await report.ref.update({ accountDeleted: true });
    }
    await db.collection("user").doc(targetUid).delete();
    await removeAccountSchedulingData(db, targetUid);

    const bucket = getStorage().bucket();
    const [profileFiles] = await bucket.getFiles({
      prefix: `profile_photos/${targetUid}/`,
    });
    await Promise.all(
      profileFiles.map((file) => file.delete({ ignoreNotFound: true })),
    );

    logger.info("Administrator permanently deleted a user account", {
      adminUid,
      targetUid,
    });
    return { uid: targetUid };
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    logger.error("Could not permanently delete a user account", {
      adminUid,
      targetUid,
      error,
    });
    throw new HttpsError(
      "internal",
      "No se pudo completar la eliminación de la cuenta.",
    );
  }
});

    export const createTutoringRequest = onCall({ region }, async (request) => {
      const studentUid = request.auth?.uid;
      if (!studentUid) {
        throw new HttpsError("unauthenticated", "Debes iniciar sesión.");
      }

      const offeringId = requireText(request.data?.offeringId, "La materia", 1, 128);
      const startMillis = requireInteger(
        request.data?.startEpochMillis,
        "La fecha",
        Date.now() + 1,
        8_640_000_000_000_000,
      );

      const db = getFirestore();
      const profileRef = db.collection("user").doc(studentUid);
      const offeringRef = db.collection("tutorOfferings").doc(offeringId);
      const requestRef = db.collection("tutoringRequests").doc();
      const startsAt = Timestamp.fromMillis(startMillis);
      const endsAt = Timestamp.fromMillis(startMillis + sessionDurationMillis);

      return db.runTransaction(async (transaction) => {
        const [profile, offering] = await Promise.all([
          transaction.get(profileRef),
          transaction.get(offeringRef),
        ]);
        const profileData = profile.data();
        const offeringData = offering.data();

        if (
          !profile.exists ||
          !isActiveProfile(profileData) ||
          !["alumno", "ambos"].includes(String(profileData?.rol).toLowerCase())
        ) {
          throw new HttpsError(
            "permission-denied",
            "Esta cuenta no puede solicitar tutorías.",
          );
        }
        if (!offering.exists || !offeringData?.active) {
          throw new HttpsError("not-found", "La materia ya no está disponible.");
        }

        const tutorUid = offeringData.tutorUid;
        if (typeof tutorUid !== "string" || tutorUid === studentUid) {
          throw new HttpsError(
            "failed-precondition",
            "No puedes solicitar tu propia tutoría.",
          );
        }
        if (
          typeof offeringData.hourlyPrice !== "number" ||
          !Number.isFinite(offeringData.hourlyPrice) ||
          typeof offeringData.subject !== "string"
        ) {
          throw new HttpsError("failed-precondition", "La materia no es válida.");
        }
        const timezoneOffsetMinutes = requireInteger(
          offeringData.timezoneOffsetMinutes,
          "La zona horaria de la materia",
          -840,
          840,
        );
        const { weekday: localWeekday, minute: localStartMinute } =
          tutorLocalParts(startMillis, timezoneOffsetMinutes);
        if (
          !isAvailableAt(
            offeringData.availability,
            localWeekday,
            localStartMinute,
          )
        ) {
          throw new HttpsError(
            "failed-precondition",
            "Ese horario ya no está disponible para esta materia.",
          );
        }
        const tutorProfile = await transaction.get(
          db.collection("user").doc(tutorUid),
        );
        if (
          !tutorProfile.exists ||
          !isActiveProfile(tutorProfile.data()) ||
          !["tutor", "ambos"].includes(
            String(tutorProfile.data()?.rol).toLowerCase(),
          )
        ) {
          throw new HttpsError(
            "failed-precondition",
            "El tutor ya no tiene una cuenta activa.",
          );
        }

        await assertNoTutorConflict(
          transaction,
          db.collection("tutoringRequests"),
          tutorUid,
          startMillis,
          startMillis + sessionDurationMillis,
        );

        transaction.create(requestRef, {
          createdAt: FieldValue.serverTimestamp(),
          availability: offeringData.availability,
          endsAt,
          hourlyPrice: offeringData.hourlyPrice,
          localStartMinute,
          localWeekday,
          modality: offeringData.modality,
          offeringId,
          startsAt,
          status: "pending",
          studentName: profileData.nombreCompleto ?? "Alumno",
          studentEmail: profileData.correo ?? "",
          studentUid,
          subject: offeringData.subject,
          timezoneOffsetMinutes,
          tutorName: offeringData.tutorName ?? "Tutor",
          tutorUid,
          updatedAt: FieldValue.serverTimestamp(),
        });

        return { requestId: requestRef.id };
      });
    });

    export const manageTutoringRequest = onCall({ region }, async (request) => {
      const actorUid = request.auth?.uid;
      if (!actorUid) {
        throw new HttpsError("unauthenticated", "Debes iniciar sesión.");
      }

      const requestId = requireText(request.data?.requestId, "La solicitud", 1, 128);
      const action = requireText(request.data?.action, "La acción", 1, 32);
      const allowedActions = new Set([
        "accept",
        "reject",
        "propose",
        "cancel",
        "accept_proposal",
        "decline_proposal",
      ]);
      if (!allowedActions.has(action)) {
        throw new HttpsError("invalid-argument", "La acción no es válida.");
      }

      const db = getFirestore();
      const requestRef = db.collection("tutoringRequests").doc(requestId);
      const profileRef = db.collection("user").doc(actorUid);

      return db.runTransaction(async (transaction) => {
        const [session, profile] = await Promise.all([
          transaction.get(requestRef),
          transaction.get(profileRef),
        ]);
        if (!session.exists) {
          throw new HttpsError("not-found", "No se encontró la solicitud.");
        }

        const data = session.data()!;
        const tutorAction = data.tutorUid === actorUid;
        const studentAction = data.studentUid === actorUid;
        if (!tutorAction && !studentAction) {
          throw new HttpsError(
            "permission-denied",
            "No tienes permiso para cambiar esta solicitud.",
          );
        }
        if (!isActiveProfile(profile.data())) {
          throw new HttpsError("permission-denied", "La cuenta no está activa.");
        }

        const status = data.status;
        const updatedAt = FieldValue.serverTimestamp();
        const offeringRef = db.collection("tutorOfferings").doc(
          String(data.offeringId),
        );

        if (tutorAction && action === "reject" && status === "pending") {
          transaction.update(requestRef, { status: "rejected", updatedAt });
          return { status: "rejected" };
        }

        if (tutorAction && action === "cancel" &&
            ["pending", "confirmed", "reschedule_pending"].includes(String(status))) {
          transaction.update(requestRef, {
            status: "cancelled_by_tutor",
            updatedAt,
          });
          return { status: "cancelled_by_tutor" };
        }

        if (tutorAction && action === "accept" && status === "pending") {
          const [offering] = await Promise.all([
            transaction.get(offeringRef),
          ]);
          const offeringData = offering.data();
          if (!offeringData) {
            throw new HttpsError(
              "failed-precondition",
              "La materia ya no está disponible.",
            );
          }
          const startMillis = timeFrom(data, "startsAt");
          const timezoneOffsetMinutes = requireInteger(
            offeringData?.timezoneOffsetMinutes,
            "La zona horaria de la materia",
            -840,
            840,
          );
          const localTime = tutorLocalParts(startMillis, timezoneOffsetMinutes);
          if (
            !isAvailableAt(
              offeringData.availability,
              localTime.weekday,
              localTime.minute,
            )
          ) {
            throw new HttpsError(
              "failed-precondition",
              "Ese horario ya no está disponible. Propón otro horario.",
            );
          }

          const endMillis = timeFrom(data, "endsAt");
          await assertNoTutorConflict(
            transaction,
            db.collection("tutoringRequests"),
            String(data.tutorUid),
            startMillis,
            endMillis,
            requestId,
          );
          transaction.update(requestRef, {
            availability: offeringData.availability,
            localStartMinute: localTime.minute,
            localWeekday: localTime.weekday,
            status: "confirmed",
            timezoneOffsetMinutes,
            updatedAt,
          });
          return { status: "confirmed" };
        }

        if (
          tutorAction &&
          action === "propose" &&
          ["pending", "confirmed"].includes(String(status))
        ) {
          const proposedMillis = requireInteger(
            request.data?.proposedStartEpochMillis,
            "La fecha propuesta",
            Date.now() + 1,
            8_640_000_000_000_000,
          );
          const offering = await transaction.get(offeringRef);
          const offeringData = offering.data();
          if (!offeringData) {
            throw new HttpsError(
              "failed-precondition",
              "La materia ya no está disponible.",
            );
          }
          const timezoneOffsetMinutes = requireInteger(
            offeringData?.timezoneOffsetMinutes,
            "La zona horaria de la materia",
            -840,
            840,
          );
          const { weekday: localWeekday, minute: localStartMinute } =
            tutorLocalParts(proposedMillis, timezoneOffsetMinutes);
          if (
            !isAvailableAt(
              offeringData?.availability,
              localWeekday,
              localStartMinute,
            )
          ) {
            throw new HttpsError(
              "failed-precondition",
              "El horario propuesto no está disponible para esta materia.",
            );
          }
          await assertNoTutorConflict(
            transaction,
            db.collection("tutoringRequests"),
            String(data.tutorUid),
            proposedMillis,
            proposedMillis + sessionDurationMillis,
            requestId,
          );

          transaction.update(requestRef, {
            availability: offeringData.availability,
            proposalFromStatus: status,
            proposedEndsAt: Timestamp.fromMillis(
              proposedMillis + sessionDurationMillis,
            ),
            proposedLocalStartMinute: localStartMinute,
            proposedLocalWeekday: localWeekday,
            proposedStartsAt: Timestamp.fromMillis(proposedMillis),
            status: "reschedule_pending",
            timezoneOffsetMinutes,
            updatedAt,
          });
          return { status: "reschedule_pending" };
        }

        if (studentAction && action === "cancel" &&
            ["pending", "confirmed", "reschedule_pending"].includes(String(status))) {
          transaction.update(requestRef, {
            status: "cancelled_by_student",
            updatedAt,
          });
          return { status: "cancelled_by_student" };
        }

        if (studentAction && action === "accept_proposal" &&
            status === "reschedule_pending") {
          const proposed = data.proposedStartsAt;
          const proposedEnd = data.proposedEndsAt;
          if (!(proposed instanceof Timestamp) || !(proposedEnd instanceof Timestamp)) {
            throw new HttpsError(
              "failed-precondition",
              "La propuesta de horario no es válida.",
            );
          }
          const startMillis = proposed.toMillis();
          await assertNoTutorConflict(
            transaction,
            db.collection("tutoringRequests"),
            String(data.tutorUid),
            startMillis,
            proposedEnd.toMillis(),
            requestId,
          );
          transaction.update(requestRef, {
            endsAt: proposedEnd,
            localStartMinute: data.proposedLocalStartMinute,
            localWeekday: data.proposedLocalWeekday,
            proposedEndsAt: FieldValue.delete(),
            proposedLocalStartMinute: FieldValue.delete(),
            proposedLocalWeekday: FieldValue.delete(),
            proposedStartsAt: FieldValue.delete(),
            proposalFromStatus: FieldValue.delete(),
            startsAt: proposed,
            status: "confirmed",
            updatedAt,
          });
          return { status: "confirmed" };
        }

        if (studentAction && action === "decline_proposal" &&
            status === "reschedule_pending") {
          const previousStatus = data.proposalFromStatus;
          if (previousStatus !== "pending" && previousStatus !== "confirmed") {
            throw new HttpsError(
              "failed-precondition",
              "No se puede restaurar el estado anterior de la tutoría.",
            );
          }
          transaction.update(requestRef, {
            proposedEndsAt: FieldValue.delete(),
            proposedLocalStartMinute: FieldValue.delete(),
            proposedLocalWeekday: FieldValue.delete(),
            proposedStartsAt: FieldValue.delete(),
            proposalFromStatus: FieldValue.delete(),
            status: previousStatus,
            updatedAt,
          });
          return { status: previousStatus };
        }

        throw new HttpsError(
          "failed-precondition",
          "La solicitud ya cambió o esta acción no está permitida.",
        );
      });
    });

    export const createTutorReview = onCall({ region }, async (request) => {
      const studentUid = request.auth?.uid;
      if (!studentUid) {
        throw new HttpsError("unauthenticated", "Debes iniciar sesión.");
      }

      const requestId = requireText(request.data?.requestId, "La tutoría", 1, 128);
      const rating = requireInteger(request.data?.rating, "La calificación", 1, 5);
      const comment = request.data?.comment === undefined
        ? ""
        : requireText(request.data.comment, "El comentario", 0, 1000);
      const db = getFirestore();
      const requestRef = db.collection("tutoringRequests").doc(requestId);
      const profileRef = db.collection("user").doc(studentUid);
      const reviewRef = db.collection("tutorReviews").doc(requestId);

      return db.runTransaction(async (transaction) => {
        const [session, profile] = await Promise.all([
          transaction.get(requestRef),
          transaction.get(profileRef),
        ]);
        if (!session.exists) {
          throw new HttpsError("not-found", "No se encontró la tutoría.");
        }

        const sessionData = session.data()!;
        const profileData = profile.data();
        if (
          !profile.exists ||
          !isActiveProfile(profileData) ||
          !["alumno", "ambos"].includes(String(profileData?.rol).toLowerCase())
        ) {
          throw new HttpsError(
            "permission-denied",
            "Esta cuenta no puede evaluar tutorías.",
          );
        }
        if (sessionData.studentUid !== studentUid) {
          throw new HttpsError(
            "permission-denied",
            "Solo el alumno de la tutoría puede evaluarla.",
          );
        }
        if (sessionData.status !== "confirmed") {
          throw new HttpsError(
            "failed-precondition",
            "Solo puedes evaluar una tutoría confirmada.",
          );
        }
        if (timeFrom(sessionData, "endsAt") > Date.now()) {
          throw new HttpsError(
            "failed-precondition",
            "Podrás evaluar al tutor cuando termine la tutoría.",
          );
        }
        if (sessionData.reviewSubmittedAt != null) {
          throw new HttpsError(
            "already-exists",
            "Esta tutoría ya fue evaluada.",
          );
        }

        const tutorUid = sessionData.tutorUid;
        if (typeof tutorUid !== "string" || !tutorUid || tutorUid === studentUid) {
          throw new HttpsError(
            "failed-precondition",
            "No se puede evaluar al tutor de esta tutoría.",
          );
        }
        const tutorProfile = await transaction.get(
          db.collection("user").doc(tutorUid),
        );
        const tutorProfileData = tutorProfile.data();
        if (
          !tutorProfile.exists ||
          !isActiveProfile(tutorProfileData) ||
          !["tutor", "ambos"].includes(
            String(tutorProfileData?.rol).toLowerCase(),
          )
        ) {
          throw new HttpsError(
            "failed-precondition",
            "El tutor ya no tiene una cuenta activa.",
          );
        }

        const ratingRef = db.collection("tutorRatings").doc(tutorUid);
        const [existingReview, currentRating] = await Promise.all([
          transaction.get(reviewRef),
          transaction.get(ratingRef),
        ]);
        if (existingReview.exists) {
          throw new HttpsError(
            "already-exists",
            "Esta tutoría ya fue evaluada.",
          );
        }

        const currentData = currentRating.data();
        const currentCount = currentData?.ratingCount ?? 0;
        const currentSum = currentData?.ratingSum ?? 0;
        if (
          typeof currentCount !== "number" ||
          !Number.isInteger(currentCount) ||
          currentCount < 0 ||
          typeof currentSum !== "number" ||
          !Number.isFinite(currentSum) ||
          currentSum < 0
        ) {
          throw new HttpsError(
            "failed-precondition",
            "El historial de calificaciones no es válido.",
          );
        }

        const ratingCount = currentCount + 1;
        const ratingSum = currentSum + rating;
        transaction.create(reviewRef, {
          authorLabel: "Alumno verificado",
          comment,
          createdAt: FieldValue.serverTimestamp(),
          rating,
          subject: sessionData.subject ?? "Tutoría",
          tutorUid,
          verified: true,
        });
        transaction.update(requestRef, {
          reviewSubmittedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.set(ratingRef, {
          ratingAverage: Math.round((ratingSum / ratingCount) * 100) / 100,
          ratingCount,
          ratingSum,
          updatedAt: FieldValue.serverTimestamp(),
        });

        return {
          ratingAverage: Math.round((ratingSum / ratingCount) * 100) / 100,
          ratingCount,
        };
      });
    });
