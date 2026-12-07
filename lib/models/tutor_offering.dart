class WeeklyAvailability {
  const WeeklyAvailability({
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
  });

  final int weekday;
  final int startMinute;
  final int endMinute;

  factory WeeklyAvailability.fromMap(Map<String, dynamic> data) {
    return WeeklyAvailability(
      weekday: (data['weekday'] as num).toInt(),
      startMinute: (data['startMinute'] as num).toInt(),
      endMinute: (data['endMinute'] as num).toInt(),
    );
  }

  Map<String, int> toMap() => {
    'weekday': weekday,
    'startMinute': startMinute,
    'endMinute': endMinute,
  };

  List<int> startTimesFor(DateTime date) {
    if (date.weekday != weekday) return const [];
    final starts = <int>[];
    for (
      var minute = startMinute;
      minute + tutoringSessionDurationMinutes <= endMinute;
      minute += tutoringSessionDurationMinutes
    ) {
      starts.add(minute);
    }
    return starts;
  }
}

class TutorOffering {
  const TutorOffering({
    required this.id,
    required this.tutorUid,
    required this.tutorName,
    required this.subject,
    required this.description,
    required this.hourlyPrice,
    required this.modality,
    required this.availability,
    required this.timezoneOffsetMinutes,
    required this.active,
    this.isDemo = false,
    this.bookable = true,
    this.demoRating,
    this.demoReviewCount,
    this.demoImageAsset,
    this.demoDaysAvailable = const [],
    this.demoTimeRanges = const [],
  });

  final String id;
  final String tutorUid;
  final String tutorName;
  final String subject;
  final String description;
  final double hourlyPrice;
  final String modality;
  final List<WeeklyAvailability> availability;
  final int timezoneOffsetMinutes;
  final bool active;
  final bool isDemo;
  final bool bookable;
  final double? demoRating;
  final int? demoReviewCount;
  final String? demoImageAsset;
  final List<String> demoDaysAvailable;
  final List<String> demoTimeRanges;

  factory TutorOffering.fromMap(String id, Map<String, dynamic> data) {
    final schedule = data['availability'];
    return TutorOffering(
      id: id,
      tutorUid: data['tutorUid'] as String? ?? '',
      tutorName: data['tutorName'] as String? ?? 'Tutor',
      subject: data['subject'] as String? ?? 'Materia',
      description: data['description'] as String? ?? '',
      hourlyPrice: (data['hourlyPrice'] as num?)?.toDouble() ?? 0,
      modality: data['modality'] as String? ?? 'Presencial',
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
      active: data['active'] as bool? ?? false,
      isDemo: data['isDemo'] as bool? ?? false,
      bookable: data['bookable'] as bool? ?? true,
      demoRating: (data['rating'] as num?)?.toDouble(),
      demoReviewCount: (data['reviews'] as num?)?.toInt(),
      demoImageAsset: data['imageAsset'] as String?,
      demoDaysAvailable: (data['daysAvailable'] as List?)
              ?.whereType<String>()
              .toList() ??
          const [],
      demoTimeRanges: (data['timeRanges'] as List?)
              ?.whereType<String>()
              .toList() ??
          const [],
    );
  }

  List<int> startTimesFor(DateTime date) {
    return availability
        .expand((window) => window.startTimesFor(date))
        .toSet()
        .toList()
      ..sort();
  }

  List<DateTime> startInstantsForLocalDate(DateTime localDate) {
    return scheduledStartInstants(
      availability: availability,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
      localDate: localDate,
    );
  }

  DateTime? firstAvailableDate({
    required DateTime from,
    int daysAhead = 180,
  }) {
    final firstDate = DateTime(from.year, from.month, from.day);
    for (var offset = 0; offset <= daysAhead; offset++) {
      final date = firstDate.add(Duration(days: offset));
      if (startInstantsForLocalDate(date).isNotEmpty) return date;
    }
    return null;
  }
}

const tutoringSessionDurationMinutes = 60;

List<DateTime> scheduledStartInstants({
  required List<WeeklyAvailability> availability,
  required int timezoneOffsetMinutes,
  required DateTime localDate,
}) {
  final selectedDate = DateTime(localDate.year, localDate.month, localDate.day);
  final utcDay = DateTime.utc(
    selectedDate.year,
    selectedDate.month,
    selectedDate.day,
  );
  final now = DateTime.now().toUtc();
  final starts = <DateTime>[];

  for (var dayOffset = -1; dayOffset <= 1; dayOffset++) {
    final tutorDate = utcDay.add(Duration(days: dayOffset));
    for (final window in availability.where(
      (window) => window.weekday == tutorDate.weekday,
    )) {
      for (
        var minute = window.startMinute;
        minute + tutoringSessionDurationMinutes <= window.endMinute;
        minute += tutoringSessionDurationMinutes
      ) {
        final startUtc = DateTime.utc(
          tutorDate.year,
          tutorDate.month,
          tutorDate.day,
          minute ~/ 60,
          minute % 60,
        ).subtract(Duration(minutes: timezoneOffsetMinutes));
        final startLocal = startUtc.toLocal();
        if (startUtc.isAfter(now) &&
            startLocal.year == selectedDate.year &&
            startLocal.month == selectedDate.month &&
            startLocal.day == selectedDate.day) {
          starts.add(startLocal);
        }
      }
    }
  }

  starts.sort();
  return starts;
}
