import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/trends/presentation/trends_calc.dart';

DateTime _d(int y, int m, int day) => DateTime(y, m, day);

void main() {
  group('streakStats', () {
    final today = _d(2026, 5, 10);
    DateTime ago(int i) => _d(2026, 5, 10 - i);

    test('keeps the run through yesterday until the new day is over', () {
      final log = [for (var i = 1; i <= 365; i++) ago(i)];
      expect(streakStats(log, today), (
        current: 365,
        longest: 365,
        weekDelta: -1,
      ));
      expect(streakStats(log, ago(-1)).current, 0);
      expect(streakStats([...log, today], today).current, 366);
    });

    test('gaps split runs, and backfilling a day joins them', () {
      final log = [today, ago(1), ago(3), ago(4), ago(5), ago(6), ago(7)];
      expect(streakStats(log, today), (current: 2, longest: 5, weekDelta: 5));
      expect(streakStats([...log, ago(2)], today), (
        current: 8,
        longest: 8,
        weekDelta: 6,
      ));
    });

    test(
      'counts distinct days, ignoring order, duplicates and future logs',
      () {
        final log = [ago(3), today, ago(1), today, ago(-1), ago(1), ago(-2)];
        expect(streakStats(log, today), (current: 2, longest: 2, weekDelta: 3));
        expect(streakStats([ago(-1)], today), (
          current: 0,
          longest: 0,
          weekDelta: 0,
        ));
        expect(streakStats([], today), (current: 0, longest: 0, weekDelta: 0));
      },
    );
  });

  test('weight trend counts crossed midnights with unequal reading times', () {
    final rate = weightTrendRate([
      (date: DateTime(2026, 3, 28, 23, 30), kg: 70.0),
      (date: DateTime(2026, 4, 4, 8), kg: 71.0),
    ]);
    expect(rate, closeTo(1, 0.0001));
  });

  group('weightTrendRate', () {
    test('fewer than two points gives null', () {
      expect(weightTrendRate([(date: _d(2026, 5, 1), kg: 80)]), isNull);
      expect(weightTrendRate(const []), isNull);
    });

    test('steady loss gives a negative weekly rate', () {
      final points = [
        (date: _d(2026, 5, 1), kg: 80.0),
        (date: _d(2026, 5, 8), kg: 79.0),
      ];
      expect(weightTrendRate(points), closeTo(-1.0, 1e-6));
    });

    test('flat trend gives zero', () {
      final points = [
        (date: _d(2026, 5, 1), kg: 80.0),
        (date: _d(2026, 5, 8), kg: 80.0),
      ];
      expect(weightTrendRate(points), closeTo(0, 1e-6));
    });

    test('steady gain gives a positive weekly rate', () {
      final points = [
        (date: _d(2026, 5, 1), kg: 80.0),
        (date: _d(2026, 5, 8), kg: 81.0),
      ];
      expect(weightTrendRate(points), closeTo(1.0, 1e-6));
    });
  });
}
