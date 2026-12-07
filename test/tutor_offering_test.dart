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

  group('TutorOffering', () {
    test('keeps real offerings bookable by default', () {
      final offering = TutorOffering.fromMap('real', {
        'active': true,
        'tutorName': 'Tutor',
        'subject': 'Matemáticas',
      });

      expect(offering.isDemo, isFalse);
      expect(offering.bookable, isTrue);
    });

    test('marks demonstration offerings as non-bookable', () {
      final offering = TutorOffering.fromMap('demo', {
        'active': true,
        'bookable': false,
        'isDemo': true,
        'daysAvailable': ['Lun'],
        'timeRanges': ['Tarde'],
        'tutorName': 'Maria Teresa',
        'subject': 'Cálculo Diferencial',
      });

      expect(offering.isDemo, isTrue);
      expect(offering.bookable, isFalse);
      expect(offering.demoDaysAvailable, ['Lun']);
      expect(offering.demoTimeRanges, ['Tarde']);
    });

    test('finds the next date with an available tutoring slot', () {
      final today = DateTime.now();
      final firstDate = DateTime(today.year, today.month, today.day);
      final nextDate = firstDate.add(const Duration(days: 1));
      final offering = TutorOffering(
        id: 'offering',
        tutorUid: 'tutor',
        tutorName: 'Tutor',
        subject: 'Matemáticas',
        description: '',
        hourlyPrice: 200,
        modality: 'En línea',
        availability: [
          WeeklyAvailability(
            weekday: nextDate.weekday,
            startMinute: 12 * 60,
            endMinute: 13 * 60,
          ),
        ],
        timezoneOffsetMinutes: today.timeZoneOffset.inMinutes,
        active: true,
      );

      expect(offering.firstAvailableDate(from: firstDate), nextDate);
    });
  });
}
