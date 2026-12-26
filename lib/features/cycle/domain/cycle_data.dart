import 'dart:convert';

DateTime cycleDate(DateTime date) => DateTime(date.year, date.month, date.day);
int cycleDays(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

class PeriodRecord {
  final String id;
  final DateTime start;

  /// Only a user-confirmed last day counts towards average duration.
  final DateTime? end;

  /// The last day the user explicitly answered "still going".
  final DateTime? continuedThrough;

  /// Freeze a missed check-in when a later cycle is logged. This keeps the
  /// first start without making the estimated date a completed observation.
  final DateTime? estimatedEnd;
  bool get pending => end == null && estimatedEnd == null;

  /// Exclude the interval ending at this start when logging was incomplete.
  final bool gapBefore;

  const PeriodRecord({
    required this.id,
    required this.start,
    this.end,
    this.continuedThrough,
    this.estimatedEnd,
    this.gapBefore = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'start': start.toIso8601String(),
    'end': end?.toIso8601String(),
    if (continuedThrough != null)
      'continuedThrough': continuedThrough!.toIso8601String(),
    if (estimatedEnd != null) 'estimatedEnd': estimatedEnd!.toIso8601String(),
    'gapBefore': gapBefore,
  };

  factory PeriodRecord.fromJson(Map<String, dynamic> json) => PeriodRecord(
    id: json['id'] as String,
    start: cycleDate(DateTime.parse(json['start'] as String)),
    end: json['end'] == null
        ? null
        : cycleDate(DateTime.parse(json['end'] as String)),
    continuedThrough: json['continuedThrough'] == null
        ? null
        : cycleDate(DateTime.parse(json['continuedThrough'] as String)),
    estimatedEnd: json['estimatedEnd'] == null
        ? null
        : cycleDate(DateTime.parse(json['estimatedEnd'] as String)),
    gapBefore: json['gapBefore'] as bool? ?? false,
  );
}

class CycleData {
  final bool enabled;
  final int guessedCycleDays;
  final int guessedPeriodDays;
  final DateTime? guessedStart;
  final DateTime? expectedOverride;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final List<PeriodRecord> records;

  const CycleData({
    this.enabled = false,
    this.guessedCycleDays = 28,
    this.guessedPeriodDays = 5,
    this.guessedStart,
    this.expectedOverride,
    this.reminderEnabled = false,
    this.reminderHour = 9,
    this.reminderMinute = 0,
    this.records = const [],
  });

  CycleData copyWith({
    bool? enabled,
    int? guessedCycleDays,
    int? guessedPeriodDays,
    DateTime? guessedStart,
    DateTime? expectedOverride,
    bool clearExpected = false,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    List<PeriodRecord>? records,
  }) => CycleData(
    enabled: enabled ?? this.enabled,
    guessedCycleDays: guessedCycleDays ?? this.guessedCycleDays,
    guessedPeriodDays: guessedPeriodDays ?? this.guessedPeriodDays,
    guessedStart: guessedStart ?? this.guessedStart,
    expectedOverride: clearExpected
        ? null
        : expectedOverride ?? this.expectedOverride,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
    records: List.unmodifiable(records ?? this.records),
  );

  List<PeriodRecord> get sorted =>
      [...records]..sort((a, b) => a.start.compareTo(b.start));
  List<int> get cycleLengths {
    final rows = sorted;
    return [
      for (var i = 1; i < rows.length; i++)
        if (!rows[i].gapBefore) cycleDays(rows[i - 1].start, rows[i].start),
    ];
  }

  List<int> get periodLengths => [
    for (final row in sorted)
      if (row.end != null) cycleDays(row.start, row.end!) + 1,
  ];
  double _average(List<int> values, int fallback) {
    final recent = values.reversed.take(6).toList();
    return recent.isEmpty
        ? fallback.toDouble()
        : recent.reduce((a, b) => a + b) / recent.length;
  }

  /// Intervals further than this from the usual length are left out of the
  /// average; they are usually spotting, a missed log or a one-off.
  static const unusualCycleDays = 6;

  /// Up to six recent intervals for the average, newest first, and how many
  /// unusual ones were passed over to find them.
  ({List<int> counted, int unusual}) get _recentCycles {
    final all = cycleLengths.reversed.toList();
    // One interval cannot be unusual on its own; it takes three to tell.
    final recent = all.take(12).toList()..sort();
    final mid = recent.length ~/ 2;
    final usual = recent.length < 3
        ? null
        : recent.length.isOdd
        ? recent[mid].toDouble()
        : (recent[mid - 1] + recent[mid]) / 2;
    final counted = <int>[];
    var unusual = 0;
    for (final length in all) {
      if (counted.length == 6) break;
      if (usual != null && (length - usual).abs() > unusualCycleDays) {
        unusual++;
      } else {
        counted.add(length);
      }
    }
    // Too irregular to single anything out: use the plain recent intervals.
    if (counted.isEmpty) return (counted: all.take(6).toList(), unusual: 0);
    return (counted: counted, unusual: unusual);
  }

  List<int> get countedCycles => _recentCycles.counted;
  int get unusualCycles => _recentCycles.unusual;
  double get averageCycle {
    final counted = countedCycles;
    return counted.isEmpty
        ? guessedCycleDays.toDouble()
        : counted.reduce((a, b) => a + b) / counted.length;
  }

  double get averagePeriod => _average(periodLengths, guessedPeriodDays);
  DateTime? get _lastStart => sorted.isEmpty ? guessedStart : sorted.last.start;
  DateTime? get expectedStart {
    if (expectedOverride != null) return expectedOverride;
    final start = _lastStart;
    return start == null
        ? null
        : DateTime(start.year, start.month, start.day + averageCycle.round());
  }

  PeriodRecord? get pending => records.where((r) => r.pending).firstOrNull;

  /// The start is day one. A negative answer only extends to the next local
  /// calendar day. Legacy open records get the same finite window on read.
  DateTime? get checkInDay {
    final row = pending;
    if (row == null) return null;
    final from = row.continuedThrough ?? row.start;
    final offset = row.continuedThrough == null ? averagePeriod.round() - 1 : 1;
    return DateTime(from.year, from.month, from.day + offset);
  }

  bool expiredOn(DateTime today) =>
      checkInDay?.isBefore(cycleDate(today)) ?? false;

  CycleData answerCheckIn({required bool ended, required DateTime day}) {
    final row = pending;
    if (row == null) throw StateError('No pending cycle');
    final date = cycleDate(day);
    if (date.isBefore(row.start) || (!ended && date != checkInDay)) {
      throw const FormatException('Invalid check-in date');
    }
    final updated = PeriodRecord(
      id: row.id,
      start: row.start,
      gapBefore: row.gapBefore,
      end: ended ? date : null,
      continuedThrough: ended ? null : date,
    );
    return copyWith(
      records: [for (final r in records) r.id == row.id ? updated : r],
    );
  }

  /// A missed answer must never block the next start. Keep the old record
  /// editable in History, with its estimated end separate from confirmed ends.
  CycleData withRecord(PeriodRecord updated) {
    final due = checkInDay;
    return copyWith(
      records: [
        for (final r in records)
          if (r.id != updated.id)
            if (r.pending && due != null && updated.start.isAfter(due))
              PeriodRecord(
                id: r.id,
                start: r.start,
                gapBefore: r.gapBefore,
                continuedThrough: r.continuedThrough,
                estimatedEnd: due,
              )
            else
              r,
        updated,
      ],
      clearExpected: true,
    );
  }

  bool recordedOn(DateTime day, DateTime today) {
    final date = cycleDate(day);
    return !date.isAfter(cycleDate(today)) &&
        records.any(
          (r) =>
              !date.isBefore(r.start) &&
              !date.isAfter(r.end ?? r.continuedThrough ?? r.start),
        );
  }

  /// Only the confirmed portion gets a solid ring. The remainder of the
  /// finite estimate stays dotted even if the check-in was missed.
  bool estimatedOn(DateTime day, DateTime today) {
    final date = cycleDate(day);
    return records.any(
          (r) =>
              r.end == null &&
              date.isAfter(r.continuedThrough ?? r.start) &&
              !date.isAfter(r.estimatedEnd ?? checkInDay!),
        ) ||
        (!date.isBefore(cycleDate(today)) && predictedOn(day));
  }

  /// Forecasts repeat without end. Starts are spaced by the unrounded average
  /// from one anchor, so a 29.4-day average does not drift over the months.
  bool predictedOn(DateTime day) {
    final anchor = expectedOverride ?? _lastStart;
    if (anchor == null) return false;
    // A moved forecast is itself the next start; otherwise skip the anchor.
    final first = expectedOverride == null ? 1 : 0;
    final cycle = averageCycle;
    final period = averagePeriod.round().clamp(1, cycle.round());
    final offset = cycleDays(anchor, day);
    final nearest = (offset / cycle).floor();
    for (var n = nearest - 1; n <= nearest + 1; n++) {
      if (n < first) continue;
      final start = (n * cycle).round();
      if (offset >= start && offset < start + period) return true;
    }
    return false;
  }

  void validate({DateTime? today}) {
    if (guessedCycleDays < 1 ||
        guessedCycleDays > 366 ||
        guessedPeriodDays < 1 ||
        guessedPeriodDays > guessedCycleDays ||
        reminderHour < 0 ||
        reminderHour > 23 ||
        reminderMinute < 0 ||
        reminderMinute > 59) {
      throw const FormatException('Invalid cycle settings');
    }
    final rows = sorted;
    final ids = <String>{};
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final last = r.end ?? r.estimatedEnd ?? r.continuedThrough;
      final previousEnd = i == 0
          ? null
          : rows[i - 1].end ?? rows[i - 1].estimatedEnd;
      if (r.id.isEmpty ||
          !ids.add(r.id) ||
          (r.end != null &&
              (r.estimatedEnd != null || r.continuedThrough != null)) ||
          (last != null && last.isBefore(r.start)) ||
          (r.continuedThrough != null &&
              (r.continuedThrough!.isBefore(r.start) ||
                  (r.estimatedEnd?.isBefore(r.continuedThrough!) ?? false))) ||
          (today != null &&
              (r.start.isAfter(cycleDate(today)) ||
                  (last?.isAfter(cycleDate(today)) ?? false))) ||
          (i > 0 && (previousEnd == null || !r.start.isAfter(previousEnd)))) {
        throw const FormatException('Overlapping or invalid period dates');
      }
    }
  }

  String encode() => jsonEncode({
    'version': 1,
    'enabled': enabled,
    'guessedCycleDays': guessedCycleDays,
    'guessedPeriodDays': guessedPeriodDays,
    'guessedStart': guessedStart?.toIso8601String(),
    'expectedOverride': expectedOverride?.toIso8601String(),
    'reminderEnabled': reminderEnabled,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'records': records.map((r) => r.toJson()).toList(),
  });

  factory CycleData.decode(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['version'] != 1) {
      throw const FormatException('Unsupported cycle version');
    }
    final data = CycleData(
      enabled: j['enabled'] as bool,
      guessedCycleDays: j['guessedCycleDays'] as int,
      guessedPeriodDays: j['guessedPeriodDays'] as int,
      guessedStart: j['guessedStart'] == null
          ? null
          : cycleDate(DateTime.parse(j['guessedStart'])),
      expectedOverride: j['expectedOverride'] == null
          ? null
          : cycleDate(DateTime.parse(j['expectedOverride'])),
      reminderEnabled: j['reminderEnabled'] as bool,
      reminderHour: j['reminderHour'] as int,
      reminderMinute: j['reminderMinute'] as int,
      records: List.unmodifiable(
        (j['records'] as List).map(
          (r) => PeriodRecord.fromJson(Map<String, dynamic>.from(r)),
        ),
      ),
    );
    data.validate();
    return data;
  }
}
