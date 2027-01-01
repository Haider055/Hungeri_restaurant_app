class Shift {
  /// "HH:mm". Closing at or before opening means after midnight.
  final String opensAt;
  final String closesAt;
  const Shift(this.opensAt, this.closesAt);

  bool get pastMidnight => closesAt.compareTo(opensAt) <= 0;

  String get label => '$opensAt to $closesAt';
}

class DayHours {
  /// 1 is Monday.
  final int day;
  final String name;
  final List<Shift> shifts;
  const DayHours(this.day, this.name, this.shifts);

  DayHours withShifts(List<Shift> shifts) => DayHours(day, name,
      [...shifts]..sort((a, b) => a.opensAt.compareTo(b.opensAt)));
}

class WeekHours {
  final List<DayHours> days;
  const WeekHours(this.days);

  /// With no hours at all, the server takes orders around the clock.
  bool get isEmpty => days.every((d) => d.shifts.isEmpty);

  WeekHours withDay(DayHours day) =>
      WeekHours([for (final d in days) d.day == day.day ? day : d]);

  WeekHours withEveryDay(List<Shift> shifts) =>
      WeekHours([for (final d in days) d.withShifts(shifts)]);

  List<Map<String, dynamic>> toShifts() => [
        for (final d in days)
          for (final s in d.shifts)
            {'day': d.day, 'opens_at': s.opensAt, 'closes_at': s.closesAt},
      ];

  factory WeekHours.fromJson(Map<String, dynamic> j) => WeekHours([
        for (final d in (j['days'] as List? ?? const []).whereType<Map>())
          DayHours(
            (d['day'] as num).toInt(),
            '${d['name']}',
            [
              for (final s in (d['shifts'] as List? ?? const []).whereType<Map>())
                Shift('${s['opens_at']}', '${s['closes_at']}'),
            ],
          ),
      ]);
}

/// A day off, or any stretch the outlet is shut.
class Closure {
  final int id;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? reason;
  final bool isActive;
  final bool hasEnded;
  const Closure({
    required this.id,
    this.startsAt,
    this.endsAt,
    this.reason,
    required this.isActive,
    required this.hasEnded,
  });

  factory Closure.fromJson(Map<String, dynamic> j) => Closure(
        id: (j['id'] as num).toInt(),
        startsAt: DateTime.tryParse('${j['starts_at']}')?.toLocal(),
        endsAt: DateTime.tryParse('${j['ends_at']}')?.toLocal(),
        reason: j['reason']?.toString(),
        isActive: j['is_active'] == true,
        hasEnded: j['has_ended'] == true,
      );
}
