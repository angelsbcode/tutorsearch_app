import { applicationDefault, initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";

const email = process.argv[2]?.trim().toLowerCase();
if (!email) {
  console.error("Uso: npm run grant-admin -- correo@dominio.com");
  process.exitCode = 1;
} else {
  initializeApp({
    credential: applicationDefault(),
    projectId: process.env.GCLOUD_PROJECT ?? "tutorsearchapp-b7d46",
  });

  try {
    const user = await getAuth().getUserByEmail(email);
    await getAuth().setCustomUserClaims(user.uid, {
      ...user.customClaims,
      admin: true,
    });
    console.log(`Permisos de administrador asignados a ${email}.`);
    console.log("El usuario debe cerrar sesión y volver a iniciarla.");
  } catch (error) {
    console.error("No se pudieron asignar los permisos de administrador:", error);
    process.exitCode = 1;
  }
}
