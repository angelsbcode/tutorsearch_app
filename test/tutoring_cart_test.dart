import 'package:flutter_test/flutter_test.dart';
import 'package:tutorsearch_app/models/tutor_offering.dart';
import 'package:tutorsearch_app/models/tutoring_cart_item.dart';

void main() {
  const offering = TutorOffering(
    id: 'algebra',
    tutorUid: 'tutor-1',
    tutorName: 'Tutor Uno',
    subject: 'Álgebra',
    description: '',
    hourlyPrice: 250,
    modality: 'En línea',
    availability: [],
    timezoneOffsetMinutes: 0,
    active: true,
  );

  test('cart item charges the listed price for a one-hour session', () {
    final item = TutoringCartItem(
      offering: offering,
      startsAt: DateTime(2026, 12, 10, 10),
    );

    expect(item.price, 250);
    expect(item.id, 'algebra_${item.startsAt.toUtc().millisecondsSinceEpoch}');
  });

  test('cart detects overlapping sessions but permits adjacent ones', () {
    final first = TutoringCartItem(
      offering: offering,
      startsAt: DateTime(2026, 12, 10, 10),
    );
    final overlapping = TutoringCartItem(
      offering: offering,
      startsAt: DateTime(2026, 12, 10, 10, 30),
    );
    final adjacent = TutoringCartItem(
      offering: offering,
      startsAt: DateTime(2026, 12, 10, 11),
    );

    expect(first.conflictsWith(overlapping), isTrue);
    expect(first.conflictsWith(adjacent), isFalse);
  });
}
