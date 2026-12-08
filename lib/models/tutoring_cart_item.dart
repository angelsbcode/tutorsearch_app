import 'tutor_offering.dart';

class TutoringCartItem {
  const TutoringCartItem({required this.offering, required this.startsAt});

  final TutorOffering offering;
  final DateTime startsAt;

  String get id => '${offering.id}_${startsAt.toUtc().millisecondsSinceEpoch}';

  double get price => offering.hourlyPrice;

  bool conflictsWith(TutoringCartItem other) {
    final sessionDuration = Duration(minutes: tutoringSessionDurationMinutes);
    final endsAt = startsAt.add(sessionDuration);
    final otherEndsAt = other.startsAt.add(sessionDuration);
    return startsAt.isBefore(otherEndsAt) && other.startsAt.isBefore(endsAt);
  }
}
