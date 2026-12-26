import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/data/dbo/intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_type_dbo.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/presentation/main_navigation.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/body_measurement_log_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_gender_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_pal_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/core/domain/entity/water_intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_body_measurement_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
import 'package:opennutritracker/core/utils/calc/calendar_day_calc.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';

class _Intakes extends Fake implements IntakeRepository {
  final entries = <IntakeDBO>[];

  void log(DateTime dateTime, {double amount = 30}) {
    entries.add(
      IntakeDBO(
        id: entries.length.toString(),
        unit: 'g',
        amount: amount,
        type: IntakeTypeDBO.snack,
        meal: MealDBO.fromJson({
          'source': 'custom',
          'mealUnit': 'g',
          'nutriments': {
            'energyKcal100': 200,
            'carbohydrates100': 30,
            'fat100': 4,
            'proteins100': 11,
          },
        }),
        dateTime: dateTime,
      ),
    );
  }

  @override
  Future<List<IntakeDBO>> getAllIntakesDBO() async => entries;
}

class _FakeGetTrackedDayUsecase implements GetTrackedDayUsecase {
  final List<({DateTime start, DateTime end})> rangeCalls = [];
  List<TrackedDayEntity> result = [];
  bool throws = false;

  @override
  Future<List<TrackedDayEntity>> getTrackedDaysByRange(
    DateTime start,
    DateTime end,
  ) async {
    rangeCalls.add((start: start, end: end));
    if (throws) throw Exception('boom');
    return result;
  }

  @override
  Future<TrackedDayEntity?> getTrackedDay(DateTime day) async => null;
}

/// The bloc pulls the full weight history (getAllEntries) and windows it in
/// the UI, mirroring the weight-history screen.
class _FakeGetWeightLogUsecase implements GetWeightLogUsecase {
  List<WeightLogEntity> result = [];
  int getAllCalls = 0;

  @override
  Future<List<WeightLogEntity>> getAllEntries() async {
    getAllCalls++;
    return List.of(result);
  }

  @override
  Future<List<WeightLogEntity>> getEntriesInRange(
    DateTime start,
    DateTime end,
  ) async => List.of(result);

  @override
  Future<WeightLogEntity?> getEntry(DateTime date) async {
    return result.cast<WeightLogEntity?>().firstWhere(
      (entry) => entry!.date == date,
      orElse: () => null,
    );
  }
}

class _FakeGetBodyMeasurementLogUsecase
    implements GetBodyMeasurementLogUsecase {
  List<BodyMeasurementLogEntity> result = [];

  @override
  Future<List<BodyMeasurementLogEntity>> getAllEntries() async =>
      List.of(result);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetUserUsecase implements GetUserUsecase {
  @override
  Future<UserEntity> getUserData() async => UserEntity(
    birthday: DateTime(1990, 1, 1),
    heightCM: 175,
    weightKG: 75,
    gender: UserGenderEntity.female,
    goal: UserWeightGoalEntity.maintainWeight,
    pal: UserPALEntity.active,
  );

  @override
  Future<bool> hasUserData() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetConfigUsecase implements GetConfigUsecase {
  bool usesImperialUnits = false;
  int offsetMinutes = 0;
  double? weightCorridorLowerKg;
  double? weightCorridorUpperKg;

  @override
  Future<ConfigEntity> getConfig() async => ConfigEntity(
    true,
    true,
    false,
    AppThemeEntity.system,
    usesImperialUnits: usesImperialUnits,
    usesImperialFoodUnits: usesImperialUnits,
    dayStartOffsetHours: offsetMinutes ~/ 60,
    dayStartOffsetMinutes: offsetMinutes % 60,
    bodyWeightUnit: usesImperialUnits ? BodyWeightUnit.lb : BodyWeightUnit.kg,
    usesImperialHeightUnits: usesImperialUnits,
    weightCorridorLowerKg: weightCorridorLowerKg,
    weightCorridorUpperKg: weightCorridorUpperKg,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetWaterIntakeUsecase implements GetWaterIntakeUsecase {
  List<WaterIntakeEntity> result = [];

  @override
  Future<List<WaterIntakeEntity>> getAllEntries() async => result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

WeightLogEntity _wl(DateTime date, double kg) =>
    WeightLogEntity(date: date, weightKg: kg);

void main() {
  // The bloc anchors every window on midnight-today; mirror that here so the
  // expected ranges line up with what the bloc computes.
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  // The bloc ends ranges at the close of the day so a time-stamped tracked
  // day (today's) isn't excluded.
  final endOfToday = DateTime(
    now.year,
    now.month,
    now.day,
    23,
    59,
    59,
    999,
    999,
  );

  group('TrendsBloc', () {
    late _FakeGetTrackedDayUsecase trackedDay;
    late _FakeGetWeightLogUsecase weightLog;
    late _FakeGetUserUsecase user;
    late _FakeGetConfigUsecase config;
    late _FakeGetWaterIntakeUsecase water;
    late _FakeGetBodyMeasurementLogUsecase measurements;
    TrendsBloc? activeBloc;
    late _Intakes intakes;

    // Create the subscriptions in the calling test's zone. Widget tests
    // advance a virtual clock, while group setup runs on the real clock.
    TrendsBloc getBloc() => activeBloc ??= TrendsBloc(
      trackedDay,
      weightLog,
      user,
      config,
      water,
      measurements,
      intakeRepository: intakes,
    );

    setUp(() {
      trackedDay = _FakeGetTrackedDayUsecase();
      weightLog = _FakeGetWeightLogUsecase();
      user = _FakeGetUserUsecase();
      config = _FakeGetConfigUsecase();
      water = _FakeGetWaterIntakeUsecase();
      measurements = _FakeGetBodyMeasurementLogUsecase();
      intakes = _Intakes();
    });

    tearDown(() async {
      await activeBloc?.close();
      activeBloc = null;
    });

    Future<List<TrendsState>> load(LoadTrendsEvent event) {
      final bloc = getBloc();
      final emitted = bloc.stream.take(2).toList();
      bloc.add(event);
      return emitted;
    }

    test('initial state is TrendsInitial', () {
      expect(getBloc().state, isA<TrendsInitial>());
    });

    test('default load emits Loading then Loaded with rangeDays 7', () async {
      final emitted = await load(const LoadTrendsEvent());
      expect(emitted.map((s) => s.runtimeType), [TrendsLoading, TrendsLoaded]);
      expect((emitted.last as TrendsLoaded).rangeDays, 7);
    });

    test('7-day calorie window spans today-6 through today', () async {
      await load(const LoadTrendsEvent());
      expect(
        trackedDay.rangeCalls.single.start,
        CalendarDayCalc.addDays(today, -6),
      );
      expect(trackedDay.rangeCalls.single.end, endOfToday);
    });

    test('missing and stale counters cannot move food between days', () async {
      final clock = DayBoundaryCalc.clock;
      addTearDown(() => DayBoundaryCalc.clock = clock);
      DayBoundaryCalc.clock = () => DateTime(2026, 10, 12, 12);
      config.offsetMinutes = 270;
      final first = DateTime(2026, 10, 10);
      final second = DateTime(2026, 10, 11);
      intakes.log(first, amount: 100); // A date-only import.
      intakes.log(DateTime(2026, 10, 11, 4, 29), amount: 50);
      intakes.log(DateTime(2026, 10, 11, 4, 30), amount: 25);
      trackedDay.result = [
        TrackedDayEntity(day: second, calorieGoal: 2100, caloriesTracked: 920),
        TrackedDayEntity(
          day: DateTime(2026, 10, 12),
          calorieGoal: 1900,
          caloriesTracked: 500,
        ),
      ];

      for (final range in [7, 30, 90, 0]) {
        final result = await load(LoadTrendsEvent(rangeDays: range));
        final state = result.last as TrendsLoaded;
        expect(state.foodByDay, {
          first: (kcal: 300.0, carbs: 45.0, fat: 6.0, protein: 16.5),
          second: (kcal: 50.0, carbs: 7.5, fat: 1.0, protein: 2.75),
        });
        expect(state.goalDays.first.calorieGoal, 2100);
        expect(state.goalDays.first.caloriesTracked, 920);
        expect(state.foodStreak.current, 2);
        expect(state.weeklyNutrients!.loggedDays, 2);
        expect(state.windowDays, range == 0 ? 3 : range);
      }
    });

    test('food streak ignores chart range and calorie ratings', () async {
      final clock = DayBoundaryCalc.clock;
      addTearDown(() => DayBoundaryCalc.clock = clock);
      DayBoundaryCalc.clock = () => DateTime(2026, 1, 4, 12);
      config.offsetMinutes = 270;
      for (var i = 3; i <= 120; i++) {
        intakes.log(DateTime(2026, 1, 4 - i));
      }
      intakes.log(DateTime(2026, 1, 3, 4, 29)); // Jan 2
      intakes.log(DateTime(2026, 1, 3, 4, 30)); // Jan 3
      intakes.log(DateTime(2026, 1, 3, 22)); // still Jan 3
      trackedDay.result = [
        TrackedDayEntity(
          day: DateTime(2026, 1, 4),
          calorieGoal: 2000,
          caloriesTracked: 2000,
        ),
      ];
      water.result = [
        WaterIntakeEntity(
          id: 'sip',
          dateTime: DateTime(2026, 1, 4, 8),
          amountMl: 250,
        ),
      ];
      weightLog.result = [_wl(DateTime(2026, 1, 4), 75)];
      measurements.result = [
        BodyMeasurementLogEntity(date: DateTime(2026, 1, 4), waistCm: 80),
      ];
      for (final range in [7, 30, 90, 0]) {
        final result = await load(LoadTrendsEvent(rangeDays: range));
        final state = result.last as TrendsLoaded;
        expect(state.foodStreak, (current: 120, longest: 120, weekDelta: -1));
        expect(state.weeklyNutrients!.loggedDays, 6);
      }
      intakes.log(DateTime(2026, 1, 4, 9));
      final state = (await load(const LoadTrendsEvent())).last as TrendsLoaded;
      expect(state.foodStreak, (current: 121, longest: 121, weekDelta: 0));
    });

    testWidgets(
      'a mounted Trends tab sees new and deleted foods and midnight',
      (tester) async {
        final clock = DayBoundaryCalc.clock;
        addTearDown(() => DayBoundaryCalc.clock = clock);
        var now = DateTime(2026, 12, 25, 23, 59, 56);
        DayBoundaryCalc.clock = () => now;
        final bloc = getBloc();
        locator.registerSingleton<TrendsBloc>(bloc);
        addTearDown(() async {
          await locator.unregister<TrendsBloc>();
        });
        final tab = ValueNotifier(MainDestination.trends);
        addTearDown(tab.dispose);
        intakes.log(DateTime(2026, 12, 24, 12));
        trackedDay.result = [
          TrackedDayEntity(day: now, calorieGoal: 1800, caloriesTracked: 999),
        ];
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: S.supportedLocales,
            home: Scaffold(
              body: ValueListenableBuilder<MainDestination>(
                valueListenable: tab,
                builder: (context, destination, child) => MainNavigationScope(
                  selectedDestination: destination,
                  selectDestination: (value) => tab.value = value,
                  child: child!,
                ),
                child: ChangeNotifierProvider(
                  create: (_) => EnergyUnitProvider(),
                  child: const TrendsPage(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(bloc.state, isA<TrendsLoaded>());
        await tester.pumpAndSettle();
        String? current() => tester
            .widget<Text>(find.byKey(const Key('food-streak-current')))
            .data;
        expect(current(), '1');
        tab.value = MainDestination.today;
        await tester.pump();
        intakes.log(now, amount: 75);
        tab.value = MainDestination.trends;
        await tester.pumpAndSettle();
        expect(current(), '2');
        LineChartData calories() =>
            tester.widget<LineChart>(find.byType(LineChart).first).data;
        final chart = calories();
        final bar = chart.lineBarsData.single;
        expect(bar.spots.map((s) => s.y), [0, 0, 0, 0, 0, 60, 150]);
        expect(chart.extraLinesData.horizontalLines.single.y, 1800);
        final tooltip = chart.lineTouchData.touchTooltipData.getTooltipItems([
          LineBarSpot(bar, 0, bar.spots[5]),
        ]).single!;
        expect(tooltip.text, 'Dec 24, 2026\n60 kcal');
        tab.value = MainDestination.today;
        await tester.pump();
        intakes.entries.removeLast();
        tab.value = MainDestination.trends;
        await tester.pumpAndSettle();
        expect(current(), '1');
        expect(calories().lineBarsData.single.spots.last.y, 0);
        now = DateTime(2026, 12, 26);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(current(), '0');
        expect(find.text('best 1'), findsOneWidget);
        trackedDay.throws = true;
        bloc.refresh();
        await tester.pumpAndSettle();
        expect(find.text('Retry'), findsOneWidget);
        trackedDay.throws = false;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(current(), '0');
        await tester.pumpWidget(const SizedBox.shrink());
      },
      timeout: const Timeout(Duration(seconds: 25)),
    );

    test('a 90-day window pulls 90 days of calories', () async {
      final emitted = await load(const LoadTrendsEvent(rangeDays: 90));
      expect((emitted.last as TrendsLoaded).rangeDays, 90);
      expect(
        trackedDay.rangeCalls.first.start,
        CalendarDayCalc.addDays(today, -89),
      );
    });

    test('weight uses the full history, not a windowed range', () async {
      await load(const LoadTrendsEvent());
      expect(weightLog.getAllCalls, 1);
    });

    test('weight entries are sorted ascending by date', () async {
      weightLog.result = [
        _wl(CalendarDayCalc.addDays(today, -1), 70),
        _wl(CalendarDayCalc.addDays(today, -3), 72),
        _wl(CalendarDayCalc.addDays(today, -2), 71),
      ];
      final emitted = await load(const LoadTrendsEvent());
      final dates = (emitted.last as TrendsLoaded).weight.map((e) => e.date);
      expect(dates.toList(), [
        CalendarDayCalc.addDays(today, -3),
        CalendarDayCalc.addDays(today, -2),
        CalendarDayCalc.addDays(today, -1),
      ]);
    });

    test(
      'carries the units and weight corridor through to the loaded state',
      () async {
        config.usesImperialUnits = true;
        config.weightCorridorLowerKg = 68;
        config.weightCorridorUpperKg = 72;
        final emitted = await load(const LoadTrendsEvent());
        final loaded = emitted.last as TrendsLoaded;
        expect(loaded.bodyWeightUnit, BodyWeightUnit.lb);
        expect(loaded.usesImperialLengthUnits, isTrue);
        expect(loaded.weightCorridorLowerKg, 68);
        expect(loaded.weightCorridorUpperKg, 72);
      },
    );

    test(
      'uses current weight as a point fallback when corridor is unset',
      () async {
        final emitted = await load(const LoadTrendsEvent());
        final loaded = emitted.last as TrendsLoaded;
        expect(loaded.weightCorridorLowerKg, 75);
        expect(loaded.weightCorridorUpperKg, 75);
      },
    );

    test('a fixed range sets windowDays equal to the chip', () async {
      final emitted = await load(const LoadTrendsEvent(rangeDays: 30));
      expect((emitted.last as TrendsLoaded).windowDays, 30);
    });

    test('the "All" range (0) spans back to the earliest data', () async {
      // Earliest signal is a weight reading 50 days ago.
      weightLog.result = [_wl(CalendarDayCalc.addDays(today, -50), 80)];
      final emitted = await load(const LoadTrendsEvent(rangeDays: 0));
      final loaded = emitted.last as TrendsLoaded;
      expect(loaded.rangeDays, 0); // the selector still shows "All"
      expect(loaded.windowDays, 51); // 50 days back, inclusive of today
    });

    test('"All" starts at the first entry, not a padded floor', () async {
      // Only a few days of history: the window is the exact span, so the
      // charts begin at the first entry instead of showing blank days before.
      weightLog.result = [_wl(CalendarDayCalc.addDays(today, -5), 80)];
      final emitted = await load(const LoadTrendsEvent(rangeDays: 0));
      expect((emitted.last as TrendsLoaded).windowDays, 6); // not floored to 30
    });

    test('"All" with no data falls back to a 30-day window', () async {
      final emitted = await load(const LoadTrendsEvent(rangeDays: 0));
      expect((emitted.last as TrendsLoaded).windowDays, 30);
    });

    test('measurement entries are sorted and extend the All window', () async {
      measurements.result = [
        BodyMeasurementLogEntity(
          date: CalendarDayCalc.addDays(today, -2),
          waistCm: 80,
        ),
        BodyMeasurementLogEntity(
          date: CalendarDayCalc.addDays(today, -40),
          waistCm: 82,
        ),
      ];

      final emitted = await load(const LoadTrendsEvent(rangeDays: 0));
      final loaded = emitted.last as TrendsLoaded;
      expect(loaded.windowDays, 41);
      expect(loaded.measurements.map((entry) => entry.waistCm), [82, 80]);
    });

    test('early drinks and energy use the same logical day as Diary', () async {
      final clock = DayBoundaryCalc.clock;
      addTearDown(() => DayBoundaryCalc.clock = clock);
      DayBoundaryCalc.clock = () => DateTime(2026, 3, 31, 4, 20);
      config.offsetMinutes = 270;
      config.usesImperialUnits = true;
      water.result = [
        WaterIntakeEntity(
          id: 'eve',
          dateTime: DateTime(2026, 3, 30, 23),
          amountMl: 200,
        ),
        WaterIntakeEntity(
          id: 'night',
          dateTime: DateTime(2026, 3, 31, 4, 19),
          amountMl: 250,
        ),
        WaterIntakeEntity(
          id: 'morning',
          dateTime: DateTime(2026, 3, 31, 4, 30),
          amountMl: 300,
        ),
      ];
      final emitted = await load(const LoadTrendsEvent());
      final loaded = emitted.last as TrendsLoaded;
      expect(loaded.logicalToday, DateTime(2026, 3, 30));
      expect(trackedDay.rangeCalls.first.start, DateTime(2026, 3, 24));
      expect(
        trackedDay.rangeCalls.first.end,
        DateTime(2026, 3, 30, 23, 59, 59, 999, 999),
      );
      expect(loaded.waterByDay[DateTime(2026, 3, 30)], 450);
      expect(loaded.waterByDay[DateTime(2026, 3, 31)], 300);
      expect(loaded.usesImperialFoodUnits, isTrue);
    });

    test('All keeps the first weight before the diary rolls over', () async {
      final clock = DayBoundaryCalc.clock;
      addTearDown(() => DayBoundaryCalc.clock = clock);
      DayBoundaryCalc.clock = () => DateTime(2026, 3, 31, 2);
      config.offsetMinutes = 180;
      weightLog.result = [_wl(DateTime(2026, 2, 28), 70)];
      final states = await load(const LoadTrendsEvent(rangeDays: 0));
      expect((states.last as TrendsLoaded).windowDays, 32);
    });

    test('a failing data source surfaces TrendsFailed', () async {
      trackedDay.throws = true;
      final emitted = await load(const LoadTrendsEvent());
      expect(emitted.map((s) => s.runtimeType), [TrendsLoading, TrendsFailed]);
    });
  });
}
