import 'package:cloud_firestore/cloud_firestore.dart';

class TutorRatingSummary {
  const TutorRatingSummary({required this.average, required this.count});

  final double average;
  final int count;

  factory TutorRatingSummary.fromMap(Map<String, dynamic> data) {
    return TutorRatingSummary(
      average: (data['ratingAverage'] as num?)?.toDouble() ?? 0,
      count: (data['ratingCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class TutorReview {
  const TutorReview({
    required this.id,
    required this.tutorUid,
    required this.subject,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.verified,
  });

  final String id;
  final String tutorUid;
  final String subject;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final bool verified;

  factory TutorReview.fromMap(String id, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    if (createdAt is! Timestamp && createdAt is! DateTime) {
      throw FormatException('La reseña no tiene una fecha válida.');
    }
    return TutorReview(
      id: id,
      tutorUid: data['tutorUid'] as String? ?? '',
      subject: data['subject'] as String? ?? 'Tutoría',
      rating: (data['rating'] as num?)?.toInt() ?? 0,
      comment: data['comment'] as String? ?? '',
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : createdAt as DateTime,
      verified: data['verified'] as bool? ?? false,
    );
  }
}
