import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/tutor_offering.dart';
import '../models/tutoring_request.dart';

class TutoringService {
  TutoringService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _offerings =>
      _firestore.collection('tutorOfferings');

  CollectionReference<Map<String, dynamic>> get _demoOfferings =>
      _firestore.collection('demoTutorOfferings');

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection('tutoringRequests');

  Stream<List<TutorOffering>> watchActiveOfferings() {
    return _offerings.where('active', isEqualTo: true).snapshots().map((
      snapshot,
    ) {
      final offerings = snapshot.docs
          .map((doc) => TutorOffering.fromMap(doc.id, doc.data()))
          .toList();
      offerings.sort((a, b) => a.subject.compareTo(b.subject));
      return offerings;
    });
  }

  Stream<List<TutorOffering>> watchDemoOfferings() {
    return _demoOfferings
        .where('active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final offerings = snapshot.docs
              .map((doc) => TutorOffering.fromMap(doc.id, doc.data()))
              .toList();
          offerings.sort((a, b) => a.subject.compareTo(b.subject));
          return offerings;
        });
  }

  Stream<List<TutorOffering>> watchTutorOfferings(String tutorUid) {
    return _offerings.where('tutorUid', isEqualTo: tutorUid).snapshots().map((
      snapshot,
    ) {
      final offerings = snapshot.docs
          .map((doc) => TutorOffering.fromMap(doc.id, doc.data()))
          .toList();
      offerings.sort((a, b) => a.subject.compareTo(b.subject));
      return offerings;
    });
  }

  Future<void> saveOffering({
    String? id,
    required String subject,
    required String description,
    required double hourlyPrice,
    required String modality,
    required List<WeeklyAvailability> availability,
    required bool active,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Inicia sesión para administrar tus materias.');
    }

    final profile = await _firestore.collection('user').doc(user.uid).get();
    final role = profile.data()?['rol'];
    final normalizedRole = role is String ? role.toLowerCase() : '';
    if (normalizedRole != 'tutor' && normalizedRole != 'ambos') {
      throw StateError('Solo las cuentas de tutor pueden publicar materias.');
    }

    final cleanSubject = subject.trim();
    final cleanDescription = description.trim();
    if (cleanSubject.isEmpty || cleanSubject.length > 80) {
      throw ArgumentError('La materia debe tener entre 1 y 80 caracteres.');
    }
    if (cleanDescription.length > 500) {
      throw ArgumentError('La descripción no puede superar 500 caracteres.');
    }
    if (!hourlyPrice.isFinite || hourlyPrice <= 0 || hourlyPrice > 100000) {
      throw ArgumentError('El precio por hora no es válido.');
    }
    if (availability.isEmpty) {
      throw ArgumentError('Selecciona al menos un día y horario disponible.');
    }

    final document = id == null ? _offerings.doc() : _offerings.doc(id);
    final data = <String, dynamic>{
      'active': active,
      'availability': availability.map((window) => window.toMap()).toList(),
      'description': cleanDescription,
      'hourlyPrice': hourlyPrice,
      'modality': modality,
      'subject': cleanSubject,
      'timezoneOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
      'tutorName': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : user.email ?? 'Tutor',
      'tutorUid': user.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (id == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
      await document.set(data);
    } else {
      await document.update(data);
    }
  }

  Future<void> deactivateOffering(String offeringId) {
    return _offerings.doc(offeringId).update({
      'active': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<TutoringRequest>> watchTutorRequests(String tutorUid) {
    return _requests.where('tutorUid', isEqualTo: tutorUid).snapshots().map((
      snapshot,
    ) {
      final requests = snapshot.docs
          .map((doc) => TutoringRequest.fromMap(doc.id, doc.data()))
          .toList();
      requests.sort((a, b) => a.startsAt.compareTo(b.startsAt));
      return requests;
    });
  }

  Stream<List<TutoringRequest>> watchStudentRequests(String studentUid) {
    return _requests.where('studentUid', isEqualTo: studentUid).snapshots().map(
      (snapshot) {
        final requests = snapshot.docs
            .map((doc) => TutoringRequest.fromMap(doc.id, doc.data()))
            .toList();
        requests.sort((a, b) => b.startsAt.compareTo(a.startsAt));
        return requests;
      },
    );
  }

  Future<void> requestTutoring({
    required TutorOffering offering,
    required DateTime startsAt,
  }) async {
    await _functions.httpsCallable('createTutoringRequest').call({
      'offeringId': offering.id,
      'startEpochMillis': startsAt.millisecondsSinceEpoch,
    });
  }

  Future<void> manageRequest({
    required String requestId,
    required String action,
    DateTime? proposedStartsAt,
  }) async {
    await _functions.httpsCallable('manageTutoringRequest').call({
      'requestId': requestId,
      'action': action,
      if (proposedStartsAt != null)
        'proposedStartEpochMillis': proposedStartsAt.millisecondsSinceEpoch,
    });
  }
}
