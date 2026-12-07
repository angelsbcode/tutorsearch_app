import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutorsearch_app/models/tutor_review.dart';

void main() {
  group('TutorReview', () {
    test('parses a verified anonymous review', () {
      final createdAt = DateTime(2026, 6, 20, 12);
      final review = TutorReview.fromMap('request-id', {
        'comment': 'Explicó muy bien.',
        'createdAt': Timestamp.fromDate(createdAt),
        'rating': 5,
        'subject': 'Matemáticas',
        'tutorUid': 'tutor-id',
        'verified': true,
      });

      expect(review.id, 'request-id');
      expect(review.rating, 5);
      expect(review.tutorUid, 'tutor-id');
      expect(review.createdAt, createdAt);
      expect(review.verified, isTrue);
    });

    test('rejects reviews without a valid creation timestamp', () {
      expect(
        () => TutorReview.fromMap('request-id', {'rating': 5}),
        throwsFormatException,
      );
    });
  });
}
