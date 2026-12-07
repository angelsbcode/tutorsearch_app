import 'package:cloud_firestore/cloud_firestore.dart';

import 'tutor_offering.dart';

class TutoringRequest {
  const TutoringRequest({
    required this.id,
    required this.offeringId,
    required this.tutorUid,
    required this.tutorName,
    required this.studentUid,
    required this.studentName,
    required this.studentEmail,
    required this.subject,
    required this.modality,
    required this.hourlyPrice,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.availability,
    required this.timezoneOffsetMinutes,
    this.proposedStartsAt,
    this.reviewSubmittedAt,
  });

  final String id;
  final String offeringId;
  final String tutorUid;
  final String tutorName;
  final String studentUid;
  final String studentName;
  final String studentEmail;
  final String subject;
  final String modality;
  final double hourlyPrice;
  final DateTime startsAt;
  final DateTime endsAt;
  final String status;
  final List<WeeklyAvailability> availability;
  final int timezoneOffsetMinutes;
  final DateTime? proposedStartsAt;
  final DateTime? reviewSubmittedAt;

  List<DateTime> startInstantsForLocalDate(DateTime localDate) {
    return scheduledStartInstants(
      availability: availability,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
      localDate: localDate,
    );
  }

  factory TutoringRequest.fromMap(String id, Map<String, dynamic> data) {
    DateTime dateFrom(String key) {
      final value = data[key];
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      throw FormatException('La solicitud no tiene una fecha válida en $key.');
    }

    final proposed = data['proposedStartsAt'];
    final reviewSubmitted = data['reviewSubmittedAt'];
    final schedule = data['availability'];
    return TutoringRequest(
      id: id,
      offeringId: data['offeringId'] as String? ?? '',
      tutorUid: data['tutorUid'] as String? ?? '',
      tutorName: data['tutorName'] as String? ?? 'Tutor',
      studentUid: data['studentUid'] as String? ?? '',
      studentName: data['studentName'] as String? ?? 'Alumno',
      studentEmail: data['studentEmail'] as String? ?? '',
      subject: data['subject'] as String? ?? 'Materia',
      modality: data['modality'] as String? ?? 'Presencial',
      hourlyPrice: (data['hourlyPrice'] as num?)?.toDouble() ?? 0,
      startsAt: dateFrom('startsAt'),
      endsAt: dateFrom('endsAt'),
      status: data['status'] as String? ?? 'pending',
      availability: schedule is List
          ? schedule
                .whereType<Map>()
                .map(
                  (entry) => WeeklyAvailability.fromMap(
                    Map<String, dynamic>.from(entry),
                  ),
                )
                .toList()
          : const [],
      timezoneOffsetMinutes:
          (data['timezoneOffsetMinutes'] as num?)?.toInt() ?? 0,
      proposedStartsAt: proposed is Timestamp
          ? proposed.toDate()
          : proposed is DateTime
          ? proposed
          : null,
      reviewSubmittedAt: reviewSubmitted is Timestamp
          ? reviewSubmitted.toDate()
          : reviewSubmitted is DateTime
          ? reviewSubmitted
          : null,
    );
  }
}
