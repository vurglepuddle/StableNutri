import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/dashboard_section.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/water_intake_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_user_activity_usecase.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';

import '../../../../fixture/meal_entity_fixtures.dart';
import '../../../../fixture/user_entity_fixtures.dart';

class _Config extends Fake implements GetConfigUsecase {
  ConfigEntity value = const ConfigEntity(
    true,
    true,
    false,
    AppThemeEntity.light,
  );
  @override
  Future<ConfigEntity> getConfig() async => value;
}

class _Intakes extends Fake implements GetIntakeUsecase {
  final lunch = <DateTime, List<IntakeEntity>>{};
  @override
  Future<List<IntakeEntity>> getBreakfastIntakeByDay(
    DateTime day, {
    int dayStartOffsetHours = 0,
    int dayStartOffsetMinutes = 0,
  }) async => [];

  @override
  Future<List<IntakeEntity>> getLunchIntakeByDay(
    DateTime day, {
    int dayStartOffsetHours = 0,
    int dayStartOffsetMinutes = 0,
  }) async => lunch[day] ?? [];

  @override
  Future<List<IntakeEntity>> getDinnerIntakeByDay(
    DateTime day, {
    int dayStartOffsetHours = 0,
    int dayStartOffsetMinutes = 0,
  }) async => [];

  @override
  Future<List<IntakeEntity>> getSnackIntakeByDay(
    DateTime day, {
    int dayStartOffsetHours = 0,
    int dayStartOffsetMinutes = 0,
  }) async => [];
}

class _Activities extends Fake implements GetUserActivityUsecase {
  @override
  Future<List<UserActivityEntity>> getUserActivityByDay(
    DateTime day, {
    int dayStartOffsetHours = 0,
    int dayStartOffsetMinutes = 0,
  }) async => [];
}

class _User extends Fake implements GetUserUsecase {
  @override
  Future<UserEntity> getUserData() async =>
      UserEntityFixtures.youngSedentaryMaleWantingToMaintainWeight;
}

class _KcalGoal extends Fake implements GetKcalGoalUsecase {
  @override
  Future<double> getKcalGoal({
    UserEntity? userEntity,
    double? totalKcalActivitiesParam,
    double? kcalUserAdjustment,
  }) async => 2000;
}

class _MacroGoal extends Fake implements GetMacroGoalUsecase {
  @override
  Future<double> getCarbsGoal(double totalCalorieGoal) async => 250;

  @override
  Future<double> getFatsGoal(double totalCalorieGoal) async => 60;

  @override
  Future<double> getProteinsGoal(double totalCalorieGoal) async => 100;
}

/// One in-memory list behind both the read and write water use cases.
class _Water {
  final entries = <WaterIntakeEntity>[];
}

class _GetWater extends Fake implements GetWaterIntakeUsecase {
  _GetWater(this.water);

  final _Water water;

  /// The real window: from the day's boundary to the next day's.
  @override
  Future<List<WaterIntakeEntity>> getEntriesForDay(
    DateTime logicalDayStart, {
    required int dayStartOffsetTotalMinutes,
  }) async {
    final from = logicalDayStart.add(
      Duration(minutes: dayStartOffsetTotalMinutes),
    );
    final to = DateTime(from.year, from.month, from.day + 1, from.hour);
    return water.entries
        .where((e) => !e.dateTime.isBefore(from) && e.dateTime.isBefore(to))
        .toList();
  }

  @override
  Future<List<WaterIntakeEntity>> getTodayEntries({
    required int dayStartOffsetTotalMinutes,
  }) {
    final now = DateTime.now();
    return getEntriesForDay(
      DateTime(now.year, now.month, now.day),
      dayStartOffsetTotalMinutes: dayStartOffsetTotalMinutes,
    );
  }

  @override
  Future<int> getQuickAddAmountMl() async => 250;
}

class _AddWater extends Fake implements AddWaterIntakeUsecase {
  _AddWater(this.water);

  final _Water water;

  @override
  Future<void> addEntry(WaterIntakeEntity entry) async =>
      water.entries.add(entry);
}

class _AddConfig extends Fake implements AddConfigUsecase {}

class _DeleteIntake extends Fake implements DeleteIntakeUsecase {}

class _UpdateIntake extends Fake implements UpdateIntakeUsecase {}

class _DeleteActivity extends Fake implements DeleteUserActivityUsecase {}

class _TrackedDay extends Fake implements AddTrackedDayUsecase {}

class _UpdateActivity extends Fake implements UpdateUserActivityUsecase {}

class _DeleteWater extends Fake implements DeleteWaterIntakeUsecase {}

void main() {
  late HomeBloc bloc;
  late List<HomeState> states;
  late StreamSubscription<HomeState> subscription;
  late _Water water;
  late _Config config;
  late _Intakes intakes;

  setUp(() async {
    water = _Water();
    config = _Config();
    intakes = _Intakes();
    bloc = HomeBloc(
      config,
      _AddConfig(),
      intakes,
      _DeleteIntake(),
      _UpdateIntake(),
      _Activities(),
      _DeleteActivity(),
      _TrackedDay(),
      _KcalGoal(),
      _MacroGoal(),
      _UpdateActivity(),
      _User(),
      _GetWater(water),
      _AddWater(water),
      _DeleteWater(),
    );
    states = [];
    subscription = bloc.stream.listen(states.add);
    bloc.add(const LoadItemsEvent());
    await bloc.stream.firstWhere((state) => state is HomeLoadedState);
    states.clear();
  });

  tearDown(() async {
    await subscription.cancel();
    await bloc.close();
  });

  Future<HomeLoadedState> nextLoaded() async =>
      await bloc.stream.firstWhere((state) => state is HomeLoadedState)
          as HomeLoadedState;

  test(
    'reordering alone updates Today, survives paging and retains hidden slots',
    () async {
      final initial = bloc.state as HomeLoadedState;
      expect(initial.headerSections, [
        DashboardSection.water,
        DashboardSection.fasting,
        DashboardSection.energy,
        DashboardSection.macros,
      ]);
      expect(initial.pageSections, [
        DashboardSection.breakfast,
        DashboardSection.lunch,
        DashboardSection.dinner,
        DashboardSection.snack,
        DashboardSection.activity,
      ]);
      final order = DashboardSection.fromNames([
        'energy',
        'snack',
        'lunch',
        'water',
        'macros',
      ]);
      config.value = ConfigEntity(
        true,
        true,
        false,
        AppThemeEntity.light,
        dashboardOrder: order,
      );
      final changed = nextLoaded();
      bloc.add(const LoadItemsEvent());
      final state = await changed;
      expect(state.headerSections, [DashboardSection.energy]);
      expect(state.pageSections.take(4), [
        DashboardSection.snack,
        DashboardSection.lunch,
        DashboardSection.water,
        DashboardSection.macros,
      ]);
      expect(state.showing(state.days.keys.first).dashboardOrder, order);
      expect(states.whereType<HomeLoadingState>(), isEmpty);
      config.value = ConfigEntity(
        true,
        true,
        false,
        AppThemeEntity.light,
        dashboardOrder: order,
        showActivityTracking: false,
        showWaterTracking: false,
        mealKcalSharesPct: const {
          'breakfast': 100,
          'lunch': 0,
          'dinner': 0,
          'snack': 0,
        },
      );
      final hidden = nextLoaded();
      bloc.add(const LoadItemsEvent());
      final filtered = await hidden;
      expect(filtered.headerSections, [
        DashboardSection.energy,
        DashboardSection.macros,
        DashboardSection.fasting,
      ]);
      expect(filtered.pageSections, [DashboardSection.breakfast]);
      expect(filtered.dashboardOrder, order);
    },
  );

  test(
    'zero-share foods remain visible only on the day they count toward',
    () async {
      final today = (bloc.state as HomeLoadedState).today;
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final item = IntakeEntity(
        id: 'lunch',
        unit: 'g',
        amount: 100,
        type: IntakeTypeEntity.lunch,
        dateTime: yesterday,
        meal: MealEntityFixtures.mealOne,
      );
      intakes.lunch[yesterday] = [item];
      config.value = const ConfigEntity(
        true,
        true,
        false,
        AppThemeEntity.light,
        mealKcalSharesPct: {
          'breakfast': 0,
          'lunch': 0,
          'dinner': 100,
          'snack': 0,
        },
      );
      final refreshed = nextLoaded();
      bloc.add(const LoadItemsEvent());
      final state = await refreshed;
      expect(state.pageSections, isNot(contains(DashboardSection.lunch)));
      expect(
        state.pageSectionsFor(state.days[yesterday]!),
        contains(DashboardSection.lunch),
      );
      final previous = state.showing(yesterday);
      expect(previous.pageSections, contains(DashboardSection.lunch));
      expect(previous.day.totalKcalSupplied, item.totalKcal);
      expect(previous.day.lunchKcalTarget, 0);
    },
  );

  test(
    'a water pour refreshes a loaded dashboard without the spinner',
    () async {
      final loaded = nextLoaded();
      await bloc.addWaterIntake(250);

      expect((await loaded).day.waterMl, 250);
      // A loading state would unmount the water card, so the poured cup
      // would appear already full instead of animating.
      expect(states.whereType<HomeLoadingState>(), isEmpty);
    },
  );

  test('a reset reload hides the previous dashboard first', () async {
    final loaded = nextLoaded();
    bloc.add(const LoadItemsEvent(reset: true));
    await loaded;

    expect(states.first, isA<HomeLoadingState>());
  });

  group('day navigation', () {
    DateTime shift(DateTime day, int days) =>
        DateTime(day.year, day.month, day.day + days);

    Future<HomeLoadedState> show(DateTime day) async {
      bloc.add(SelectDayEvent(day));
      return await bloc.stream.firstWhere(
            (state) =>
                state is HomeLoadedState &&
                state.selectedDay == day &&
                state.days.containsKey(shift(day, -1)),
          )
          as HomeLoadedState;
    }

    test('the shown day comes with its neighbours loaded', () async {
      final today = (bloc.state as HomeLoadedState).today;
      final state = bloc.state as HomeLoadedState;

      expect(state.selectedDay, today);
      expect(
        state.days.keys,
        containsAll([shift(today, -1), today, shift(today, 1)]),
      );
    });

    test('water poured on a past day stays on that day', () async {
      final today = (bloc.state as HomeLoadedState).today;
      final yesterday = shift(today, -1);
      await show(yesterday);

      final loaded = nextLoaded();
      await bloc.addWaterIntake(250);
      final state = await loaded;

      expect(state.selectedDay, yesterday);
      expect(state.day.waterMl, 250);
      expect(state.days[today]!.waterMl, 0);
      // Logged at the current clock time, on the shown day.
      final logged = water.entries.single.dateTime;
      expect(DateTime(logged.year, logged.month, logged.day), yesterday);
    });

    test('choosing today again follows today', () async {
      final today = (bloc.state as HomeLoadedState).today;
      await show(shift(today, 2));
      final state = await show(today);

      expect(state.isToday, isTrue);
      expect(bloc.selectedDay, today);
      expect(bloc.dayForNewEntries.isAfter(today), isTrue);
    });

    test('back to today leaves a far day for today', () async {
      final today = (bloc.state as HomeLoadedState).today;
      await show(shift(today, -5));

      bloc.add(const ShowTodayEvent());
      final state =
          await bloc.stream.firstWhere(
                (state) => state is HomeLoadedState && state.isToday,
              )
              as HomeLoadedState;

      expect(state.selectedDay, today);
      expect(bloc.selectedDay, today);
    });
  });
}
