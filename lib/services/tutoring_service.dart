import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/tutor_offering.dart';
import '../models/tutor_review.dart';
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
  static const _functionsRegion = 'us-central1';

  CollectionReference<Map<String, dynamic>> get _offerings =>
      _firestore.collection('tutorOfferings');

  CollectionReference<Map<String, dynamic>> get _demoOfferings =>
      _firestore.collection('demoTutorOfferings');

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection('tutoringRequests');

  CollectionReference<Map<String, dynamic>> get _reviews =>
      _firestore.collection('tutorReviews');

  CollectionReference<Map<String, dynamic>> get _ratings =>
      _firestore.collection('tutorRatings');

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
    return _demoOfferings.where('active', isEqualTo: true).snapshots().map((
      snapshot,
    ) {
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

  Stream<TutorRatingSummary?> watchTutorRating(String tutorUid) {
    return _ratings.doc(tutorUid).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : TutorRatingSummary.fromMap(data);
    });
  }

  Stream<List<TutorReview>> watchTutorReviews(String tutorUid) {
    return _reviews.where('tutorUid', isEqualTo: tutorUid).snapshots().map((
      snapshot,
    ) {
      final reviews = snapshot.docs
          .map((doc) => TutorReview.fromMap(doc.id, doc.data()))
          .toList();
      reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reviews;
    });
  }

  Future<void> requestTutoring({
    required TutorOffering offering,
    required DateTime startsAt,
  }) async {
    await _callFunction('createTutoringRequest', {
      'offeringId': offering.id,
      'startEpochMillis': startsAt.millisecondsSinceEpoch,
    });
  }

  Future<void> manageRequest({
    required String requestId,
    required String action,
    DateTime? proposedStartsAt,
  }) async {
    await _callFunction('manageTutoringRequest', {
      'requestId': requestId,
      'action': action,
      if (proposedStartsAt != null)
        'proposedStartEpochMillis': proposedStartsAt.millisecondsSinceEpoch,
    });
  }

  Future<void> submitTutorReview({
    required String requestId,
    required int rating,
    required String comment,
  }) async {
    await _callFunction('createTutorReview', {
      'requestId': requestId,
      'rating': rating,
      'comment': comment.trim(),
    });
  }

  Future<Map<String, dynamic>> _callFunction(
    String name,
    Map<String, dynamic> data,
  ) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      return _callFunctionOverHttp(name, data);
    }

    final result = await _functions
        .httpsCallable(name)
        .call<Map<String, dynamic>>(data);
    return result.data;
  }

  Future<Map<String, dynamic>> _callFunctionOverHttp(
    String name,
    Map<String, dynamic> data,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Inicia sesión para realizar esta operación.');
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('No se pudo validar tu sesión con Firebase.');
    }

    final projectId = Firebase.app().options.projectId;
    if (projectId.isEmpty) {
      throw StateError('Firebase no tiene configurado el ID del proyecto.');
    }
    final endpoint = Uri.https(
      '$_functionsRegion-$projectId.cloudfunctions.net',
      name,
    );
    final response = await http
        .post(
          endpoint,
          headers: {
            'Authorization': 'Bearer $idToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'data': data}),
        )
        .timeout(const Duration(seconds: 30));

    Map<String, dynamic>? payload;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        payload = Map<String, dynamic>.from(decoded);
      }
    } on FormatException {
      payload = null;
    }

    final functionError = payload?['error'];
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        functionError != null) {
      final error = functionError is Map
          ? Map<String, dynamic>.from(functionError)
          : const <String, dynamic>{};
      final status = error['status'];
      final code = status is String && status.isNotEmpty
          ? status.toLowerCase().replaceAll('_', '-')
          : _httpErrorCode(response.statusCode);
      final message = response.statusCode == 404
          ? 'La función "$name" no está desplegada. Cloud Functions requiere '
                'el plan Blaze y publicar las funciones.'
          : error['message'] is String
          ? error['message'] as String
          : 'Cloud Functions respondió con HTTP ${response.statusCode}.';
      throw FirebaseFunctionsException(
        code: code,
        message: message,
        details: error['details'],
      );
    }

    final result = payload?['result'] ?? payload?['data'];
    if (result is! Map) {
      throw FirebaseFunctionsException(
        code: 'internal',
        message: 'Cloud Functions devolvió una respuesta no válida.',
      );
    }
    return Map<String, dynamic>.from(result);
  }

  String _httpErrorCode(int statusCode) => switch (statusCode) {
    400 => 'invalid-argument',
    401 => 'unauthenticated',
    403 => 'permission-denied',
    404 => 'not-found',
    409 => 'already-exists',
    429 => 'resource-exhausted',
    >= 500 => 'internal',
    _ => 'unknown',
  };
}
