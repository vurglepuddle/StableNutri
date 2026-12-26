import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_dbo.dart';
import 'package:opennutritracker/core/data/dbo/config_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_type_dbo.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/meal_nutriments_dbo.dart';
import 'package:opennutritracker/core/data/dbo/physical_activity_dbo.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/meal_detail/domain/get_meal_day_usecase.dart';

import '../helpers/fake_hive_db_provider.dart';
import '../helpers/hive_test_setup.dart';

class _User extends Fake implements UserRepository {}

/// A configured day-start offset was being subtracted from the calendar day
/// the user tapped as well as from the stored entries. Subtracting six hours
/// from a midnight day label lands in the previous day, so with a 06:00
/// boundary, selecting the 20th listed the 19th's food and activities.
///
/// The two meanings are separate: a day *label* names a column and stays
/// put; only a real timestamp is resolved through the boundary.
///
/// These reads only disagree with the wall-clock date between midnight and
/// the boundary, so a test that reads the real clock passes for most of the
/// day whether the code is right or wrong. DayBoundaryCalc.clock is pinned
/// here and restored afterwards.
void main() {
  const sixAm = 6 * 60;

  group('DayBoundaryCalc.isMomentInLogicalDayMinutes', () {
    test('the selected day keeps its own entries', () {
      final label = DateTime(2026, 1, 20);

      // Logged on the 20th at noon: squarely inside the 20th's logical day.
      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          label,
          DateTime(2026, 1, 20, 12, 0),
          sixAm,
        ),
        isTrue,
      );
    });

    test('the previous day stays on the previous day', () {
      final label = DateTime(2026, 1, 20);

      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          label,
          DateTime(2026, 1, 19, 12, 0),
          sixAm,
        ),
        isFalse,
      );
    });

    test('a small-hours entry belongs to the day before it', () {
      // 03:00 on the 21st is still the 20th under a 06:00 boundary.
      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          DateTime(2026, 1, 20),
          DateTime(2026, 1, 21, 3, 0),
          sixAm,
        ),
        isTrue,
      );
      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          DateTime(2026, 1, 21),
          DateTime(2026, 1, 21, 3, 0),
          sixAm,
        ),
        isFalse,
      );
    });

    // Entries added from the diary carry the calendar cell itself as their
    // timestamp, and JsonMealImporter dates a date-only entry at local
    // midnight. Rolling those back would file every one of them a day early.
    test('a stored day label is matched verbatim, not rolled back', () {
      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          DateTime(2026, 1, 20),
          DateTime(2026, 1, 20),
          sixAm,
        ),
        isTrue,
      );
      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          DateTime(2026, 1, 20),
          DateTime.utc(2026, 1, 20),
          sixAm,
        ),
        isTrue,
      );
    });

    test('at a zero offset it is plain calendar-day equality', () {
      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          DateTime(2026, 1, 20),
          DateTime(2026, 1, 20, 2, 0),
          0,
        ),
        isTrue,
      );
      expect(
        DayBoundaryCalc.isMomentInLogicalDayMinutes(
          DateTime(2026, 1, 20),
          DateTime(2026, 1, 21, 2, 0),
          0,
        ),
        isFalse,
      );
    });
  });

  group('currentLogicalDayLabel', () {
    tearDown(() => DayBoundaryCalc.clock = DateTime.now);

    test('before the boundary, today is still yesterday', () {
      DayBoundaryCalc.clock = () => DateTime(2026, 1, 21, 2, 30);

      expect(
        DayBoundaryCalc.currentLogicalDayLabel(6, 0),
        DateTime(2026, 1, 20),
      );
    });

    test('after the boundary, today is today', () {
      DayBoundaryCalc.clock = () => DateTime(2026, 1, 21, 7, 30);

      expect(
        DayBoundaryCalc.currentLogicalDayLabel(6, 0),
        DateTime(2026, 1, 21),
      );
    });

    test('a stored minute outside 0-59 cannot inflate the offset', () {
      expect(DayBoundaryCalc.totalMinutesOf(6, 90), 6 * 60 + 59);
      expect(DayBoundaryCalc.totalMinutesOf(6, -5), 6 * 60);
    });
  });

  group('the diary reads, through the real data sources', () {
    late Box<IntakeDBO> intakeBox;
    late Box<UserActivityDBO> activityBox;
    late IntakeDataSource intakes;
    late UserActivityDataSource activities;
    late GetMealDayUsecase meals;
    late ConfigRepository config;
    late TrackedDayDataSource rows;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      Hive.init('.');
      registerHiveAdaptersOnce();

      intakeBox = await Hive.openBox<IntakeDBO>('offset_intake');
      activityBox = await Hive.openBox<UserActivityDBO>('offset_activity');
      final provider = FakeHiveDBProvider(
        intakeBox: intakeBox,
        userActivityBox: activityBox,
        configBox: await Hive.openBox<ConfigDBO>('offset_config'),
        trackedDayBox: await Hive.openBox<TrackedDayDBO>('offset_rows'),
      );
      intakes = IntakeDataSource(provider);
      activities = UserActivityDataSource(provider);
      rows = TrackedDayDataSource(provider);
      final source = ConfigDataSource(provider);
      await source.addConfig(
        ConfigDBO.empty()
          ..dayStartOffsetHours = 4
          ..dayStartOffsetMinutes = 30
          ..dailyIntakeLowerKcal = 1400
          ..dailyIntakeUpperKcal = 1700,
      );
      config = ConfigRepository(source);
      meals = GetMealDayUsecase(
        GetConfigUsecase(config),
        IntakeRepository(intakes),
      );
    });

    tearDown(() async {
      DayBoundaryCalc.clock = DateTime.now;
      await Hive.deleteFromDisk();
    });

    test(
      'the next logical day starts with no duplicate or phantom calories',
      () async {
        final night = DateTime(2026, 1, 21, 4, 29);
        final morning = DateTime(2026, 1, 21, 4, 30);
        final first = _intake('potato', night);
        final product = MealEntity.fromMealDBO(first.meal);
        await intakeBox.add(first);
        // Cached counters from an older version can be on the wrong day.
        await rows.saveTrackedDay(
          TrackedDayDBO(
            day: DateTime(2026, 1, 21),
            calorieGoal: 2500,
            caloriesTracked: 200,
          ),
        );
        expect(
          await meals.contains(night, IntakeTypeEntity.lunch, product),
          isTrue,
        );
        expect(
          await meals.contains(night, IntakeTypeEntity.dinner, product),
          isFalse,
        );
        expect(
          await meals.contains(morning, IntakeTypeEntity.lunch, product),
          isFalse,
        );
        expect(await meals.consumed(night), 100);
        expect(await meals.consumed(morning), 0);
        expect(await meals.consumed(DateTime.utc(2026, 1, 20)), 100);
        expect(await meals.consumed(DateTime(2026, 1, 21)), 0);
        expect((await rows.getTrackedDay(morning))!.caloriesTracked, 200);
        expect(await rows.hasTrackedDay(night), isFalse);
      },
    );

    test('sum every slot and exclude only the edited intake ID', () async {
      final label = DateTime(2026, 1, 20);
      await intakeBox.addAll([
        _intake('first', label),
        _intake('second', DateTime(2026, 1, 20, 10))..amount = 33.25,
        _intake('third', DateTime(2026, 1, 21, 2))..type = IntakeTypeDBO.dinner,
        _intake('tomorrow', DateTime(2026, 1, 21)),
      ]);
      expect(await meals.consumed(label), 233.25);
      expect(await meals.consumed(label, excludingId: 'second'), 200);
      expect(await meals.consumed(label, excludingId: 'absent'), 233.25);
    });

    test(
      'distinct codes and unnamed code fields never match by accident',
      () async {
        final day = DateTime(2026, 1, 20);
        final item = _intake('potato', day);
        final product = MealEntity.fromMealDBO(item.meal).copyWith(code: 'ABC');
        item.meal = MealDBO.fromMealEntity(product);
        final blank = _intake('apple', day);
        blank.meal = MealDBO.fromMealEntity(
          MealEntity.fromMealDBO(blank.meal).copyWith(code: ''),
        );
        await intakeBox.addAll([item, blank]);
        final type = IntakeTypeEntity.lunch;
        expect(await meals.contains(day, type, product), isTrue);
        expect(
          await meals.contains(day, type, product.copyWith(code: 'DEF')),
          isFalse,
        );
        final pear = MealEntity.fromMealDBO(_intake('pear', day).meal);
        expect(
          await meals.contains(day, type, pear.copyWith(code: '')),
          isFalse,
        );
      },
    );

    test(
      'a late first add and a delayed create address one credited row',
      () async {
        final writes = AddTrackedDayUsecase(TrackedDayRepository(rows));
        final label = DateTime(2026, 1, 20);
        final entry = DateTime(2026, 1, 21, 4, 29);
        await writes.addNewTrackedDay(entry, 2000, 300, 50, 90);
        await writes.addDayCaloriesTracked(entry, 225);
        await writes.addDayMacrosTracked(entry, carbsTracked: 10);
        await writes.addNewTrackedDay(label, 900, 100, 20, 10);
        final row = (await rows.getTrackedDay(label))!;
        expect(row.day, label);
        expect(row.calorieGoal, 2000);
        expect(row.caloriesTracked, 225);
        expect(row.carbsTracked, 10);
        expect(await rows.hasTrackedDay(DateTime(2026, 1, 21, 4, 30)), isFalse);
      },
    );

    test(
      'preview uses the selected day’s range and only its own activity',
      () async {
        final goal = GetKcalGoalUsecase(
          _User(),
          config,
          UserActivityRepository(activities),
        );
        await activityBox.add(_activity('walk', DateTime(2026, 1, 21, 4, 29)));
        expect(
          await goal.getKcalGoalForEntry(
            DateTime(2026, 1, 20),
            useRangeUpper: true,
          ),
          1900,
        );
        expect(
          await goal.getKcalGoalForEntry(
            DateTime(2026, 1, 21, 4, 29),
            useRangeUpper: true,
          ),
          1900,
        );
        expect(
          await goal.getKcalGoalForEntry(
            DateTime(2026, 1, 21),
            useRangeUpper: true,
          ),
          1700,
        );
      },
    );

    test('selecting a day lists that day, not the one before it', () async {
      await intakeBox.addAll([
        _intake('nineteenth', DateTime(2026, 1, 19, 12, 0)),
        _intake('twentieth', DateTime(2026, 1, 20, 12, 0)),
      ]);

      final result = await intakes.getAllIntakesByDate(
        IntakeTypeDBO.lunch,
        DateTime(2026, 1, 20),
        dayStartOffsetHours: 6,
      );

      expect(
        result.map((i) => i.id),
        ['twentieth'],
        reason:
            'the offset was applied to the tapped day as well as to the '
            'entries, so the selection slid back a day',
      );
    });

    test('a small-hours entry lists under the previous day', () async {
      await intakeBox.addAll([
        _intake('late-night', DateTime(2026, 1, 21, 3, 0)),
      ]);

      final twentieth = await intakes.getAllIntakesByDate(
        IntakeTypeDBO.lunch,
        DateTime(2026, 1, 20),
        dayStartOffsetHours: 6,
      );
      final twentyFirst = await intakes.getAllIntakesByDate(
        IntakeTypeDBO.lunch,
        DateTime(2026, 1, 21),
        dayStartOffsetHours: 6,
      );

      expect(twentieth.map((i) => i.id), ['late-night']);
      expect(twentyFirst, isEmpty);
    });

    test(
      'an entry added from the diary stays on the day it was filed under',
      () async {
        // The diary stamps the calendar cell itself as the timestamp.
        await intakeBox.addAll([
          _intake('added-from-diary', DateTime.utc(2026, 1, 20)),
        ]);

        final result = await intakes.getAllIntakesByDate(
          IntakeTypeDBO.lunch,
          DateTime(2026, 1, 20),
          dayStartOffsetHours: 6,
        );

        expect(result.map((i) => i.id), ['added-from-diary']);
      },
    );

    test('activities follow the same rule', () async {
      await activityBox.addAll([
        _activity('nineteenth', DateTime(2026, 1, 19, 12, 0)),
        _activity('twentieth', DateTime(2026, 1, 20, 12, 0)),
      ]);

      final result = await activities.getAllUserActivitiesByDate(
        DateTime(2026, 1, 20),
        dayStartOffsetHours: 6,
      );

      expect(result.map((a) => a.id), ['twentieth']);
    });

    // The mirror-image half. getTodayLunchIntake used to hand a raw
    // DateTime.now() to a query that takes a day label, which asks for the
    // wall-clock date — so between midnight and the boundary, Home listed
    // the new calendar day while the diary listed the logical one.
    test('"today" before the boundary means the previous label', () async {
      await intakeBox.addAll([
        _intake('twentieth', DateTime(2026, 1, 20, 20, 0)),
        _intake('twenty-first', DateTime(2026, 1, 21, 12, 0)),
      ]);
      // 02:30 on the 21st, with a 06:00 boundary: still the 20th.
      DayBoundaryCalc.clock = () => DateTime(2026, 1, 21, 2, 30);

      final usecase = GetIntakeUsecase(IntakeRepository(intakes));
      final result = await usecase.getTodayLunchIntake(dayStartOffsetHours: 6);

      expect(
        result.map((i) => i.id),
        ['twentieth'],
        reason:
            'Home asked for the wall-clock date instead of the logical '
            'day, so it disagreed with the diary until 06:00',
      );
    });

    test('"today" after the boundary means the current label', () async {
      await intakeBox.addAll([
        _intake('twentieth', DateTime(2026, 1, 20, 20, 0)),
        _intake('twenty-first', DateTime(2026, 1, 21, 12, 0)),
      ]);
      DayBoundaryCalc.clock = () => DateTime(2026, 1, 21, 7, 30);

      final usecase = GetIntakeUsecase(IntakeRepository(intakes));
      final result = await usecase.getTodayLunchIntake(dayStartOffsetHours: 6);

      expect(result.map((i) => i.id), ['twenty-first']);
    });

    test('a zero offset is unchanged by any of this', () async {
      await intakeBox.addAll([
        _intake('nineteenth', DateTime(2026, 1, 19, 12, 0)),
        _intake('twentieth', DateTime(2026, 1, 20, 12, 0)),
        _intake('small-hours', DateTime(2026, 1, 20, 3, 0)),
      ]);

      final result = await intakes.getAllIntakesByDate(
        IntakeTypeDBO.lunch,
        DateTime(2026, 1, 20),
      );

      expect(result.map((i) => i.id), ['twentieth', 'small-hours']);
    });
  });
}

IntakeDBO _intake(String id, DateTime when) => IntakeDBO(
  id: id,
  unit: 'g',
  amount: 100,
  type: IntakeTypeDBO.lunch,
  meal: MealDBO(
    code: null,
    name: id,
    brands: null,
    thumbnailImageUrl: null,
    mainImageUrl: null,
    url: null,
    mealQuantity: '100',
    mealUnit: 'g',
    servingQuantity: null,
    servingUnit: null,
    servingSize: null,
    source: MealSourceDBO.custom,
    nutriments: MealNutrimentsDBO(
      energyKcal100: 100,
      carbohydrates100: null,
      fat100: null,
      proteins100: null,
      sugars100: null,
      saturatedFat100: null,
      fiber100: null,
    ),
  ),
  dateTime: when,
);

UserActivityDBO _activity(String id, DateTime when) => UserActivityDBO(
  id,
  30.0,
  200.0,
  when,
  PhysicalActivityDBO(
    'running_general',
    'running, general',
    'running, general',
    8.0,
    const [],
    PhysicalActivityTypeDBO.running,
  ),
);
