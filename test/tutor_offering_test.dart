import 'package:flutter_test/flutter_test.dart';
import 'package:tutorsearch_app/models/tutor_offering.dart';

void main() {
  group('WeeklyAvailability', () {
    const monday = WeeklyAvailability(
      weekday: DateTime.monday,
      startMinute: 9 * 60 + 30,
      endMinute: 12 * 60 + 30,
    );

    test('creates one-hour slots only within its weekday window', () {
      expect(monday.startTimesFor(DateTime(2026, 6, 1)), [
        9 * 60 + 30,
        10 * 60 + 30,
        11 * 60 + 30,
      ]);
      expect(monday.startTimesFor(DateTime(2026, 6, 2)), isEmpty);
    });
  });
}
