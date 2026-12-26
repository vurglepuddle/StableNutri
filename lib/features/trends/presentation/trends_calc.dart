import 'package:opennutritracker/core/utils/calc/calendar_day_calc.dart';

typedef FoodStreak = ({int current, int longest, int weekDelta});

/// Consecutive diary days with food, across the active profile's full history.
/// Each distinct date counts once. Today is still available to log until the
/// diary rolls over, so yesterday's run stays current before the first meal.
FoodStreak streakStats(Iterable<DateTime> foodDays, DateTime today) {
  final ages = <int>{};
  for (final day in foodDays) {
    final age = CalendarDayCalc.daysBetween(day, today);
    if (age >= 0) ages.add(age);
  }
  var current = 0;
  var longest = 0;
  var weekDelta = 0;
  for (final age in ages) {
    if (age < 7) {
      weekDelta++;
    } else if (age < 14) {
      weekDelta--;
    }
    // Only start at the newest end of each run. No scan through empty years.
    if (ages.contains(age - 1)) continue;
    var length = 1;
    while (ages.contains(age + length)) {
      length++;
    }
    if (age <= 1) current = length;
    if (length > longest) longest = length;
  }
  return (current: current, longest: longest, weekDelta: weekDelta);
}

/// Linear trend through weight [points] (sorted ascending by date), returned
/// as a neutral weekly rate of change. Stable presents the configured
/// corridor rather than predicting a date for reaching a single target.
double? weightTrendRate(List<({DateTime date, double kg})> points) {
  if (points.length < 2) return null;

  final first = points.first.date;
  final xs = [
    for (final p in points)
      CalendarDayCalc.daysBetween(first, p.date).toDouble(),
  ];
  final ys = [for (final p in points) p.kg];
  final n = points.length;
  final meanX = xs.reduce((a, b) => a + b) / n;
  final meanY = ys.reduce((a, b) => a + b) / n;

  var numerator = 0.0;
  var denominator = 0.0;
  for (var i = 0; i < n; i++) {
    numerator += (xs[i] - meanX) * (ys[i] - meanY);
    denominator += (xs[i] - meanX) * (xs[i] - meanX);
  }
  final slopePerDay = denominator == 0 ? 0.0 : numerator / denominator;
  final ratePerWeek = slopePerDay * 7;

  return ratePerWeek;
}
