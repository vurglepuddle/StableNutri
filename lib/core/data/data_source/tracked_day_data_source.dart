import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';

class TrackedDayDataSource {
  final log = Logger('TrackedDayDataSource');
  final HiveDBProvider _db;

  TrackedDayDataSource(this._db);

  Box<TrackedDayDBO> get _trackedDayBox => _db.trackedDayBox;

  /// The same entry may arrive as a clock time on add and a calendar
  /// label on edit/delete. Both must address the row the diary lists it on.
  DateTime _label(DateTime day) => DayBoundaryCalc.isDayLabel(day)
      ? day
      : DayBoundaryCalc.logicalDayOfEntry(
          day,
          ConfigDataSource(_db).dayStartOffsetTotalMinutes,
        );

  /// A second writer may have created and credited this row while the first
  /// was calculating its goals. Do not await between checking and inserting.
  Future<void> saveTrackedDayIfAbsent(TrackedDayDBO row) async {
    row.day = _label(row.day);
    final key = row.day.toParsedDay();
    final box = _trackedDayBox;
    if (!box.containsKey(key)) await box.put(key, row);
  }

  Future<void> saveTrackedDay(TrackedDayDBO trackedDayDBO) async {
    log.fine('Updating tracked day in db');
    await _trackedDayBox.put(trackedDayDBO.day.toParsedDay(), trackedDayDBO);
  }

  Future<void> saveAllTrackedDays(List<TrackedDayDBO> trackedDayDBOList) async {
    log.fine('Updating tracked days in db');
    await _trackedDayBox.putAll({
      for (var trackedDayDBO in trackedDayDBOList)
        trackedDayDBO.day.toParsedDay(): trackedDayDBO,
    });
  }

  Future<List<TrackedDayDBO>> getAllTrackedDays() async {
    return _trackedDayBox.values.toList();
  }

  Future<TrackedDayDBO?> getTrackedDay(DateTime day) async {
    return _trackedDayBox.get(_label(day).toParsedDay());
  }

  Future<List<TrackedDayDBO>> getTrackedDaysInRange(
    DateTime start,
    DateTime end,
  ) async {
    List<TrackedDayDBO> trackedDays = _trackedDayBox.values
        .where(
          (trackedDay) =>
              !trackedDay.day.isBefore(start) && !trackedDay.day.isAfter(end),
        )
        .toList();
    return trackedDays;
  }

  Future<bool> hasTrackedDay(DateTime day) async =>
      _trackedDayBox.containsKey(_label(day).toParsedDay());

  Future<void> updateDayCalorieGoal(DateTime day, double calorieGoal) async {
    log.fine('Updating tracked day total calories');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      updateDay.calorieGoal = calorieGoal;
      await updateDay.save();
    }
  }

  Future<void> increaseDayCalorieGoal(DateTime day, double amount) async {
    log.fine('Increasing tracked day total calories');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      updateDay.calorieGoal += amount;
      await updateDay.save();
    }
  }

  Future<void> reduceDayCalorieGoal(DateTime day, double amount) async {
    log.fine('Reducing tracked day total calories');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      updateDay.calorieGoal -= amount;
      await updateDay.save();
    }
  }

  Future<void> addDayCaloriesTracked(DateTime day, double addCalories) async {
    log.fine('Adding new tracked day calories');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      updateDay.caloriesTracked += addCalories;
      await updateDay.save();
    }
  }

  Future<void> decreaseDayCaloriesTracked(
    DateTime day,
    double addCalories,
  ) async {
    log.fine('Decreasing tracked day calories');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      updateDay.caloriesTracked -= addCalories;
      await updateDay.save();
    }
  }

  Future<void> updateDayMacroGoals(
    DateTime day, {
    double? carbsGoal,
    double? fatGoal,
    double? proteinGoal,
  }) async {
    log.fine('Updating tracked day macro goals');

    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      if (carbsGoal != null) {
        updateDay.carbsGoal = carbsGoal;
      }
      if (fatGoal != null) {
        updateDay.fatGoal = fatGoal;
      }
      if (proteinGoal != null) {
        updateDay.proteinGoal = proteinGoal;
      }
      await updateDay.save();
    }
  }

  Future<void> increaseDayMacroGoal(
    DateTime day, {
    double? carbsAmount,
    double? fatAmount,
    double? proteinAmount,
  }) async {
    log.fine('Increasing tracked day macro goals');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      if (carbsAmount != null) {
        updateDay.carbsGoal = (updateDay.carbsGoal ?? 0) + carbsAmount;
      }
      if (fatAmount != null) {
        updateDay.fatGoal = (updateDay.fatGoal ?? 0) + fatAmount;
      }
      if (proteinAmount != null) {
        updateDay.proteinGoal = (updateDay.proteinGoal ?? 0) + proteinAmount;
      }
      await updateDay.save();
    }
  }

  Future<void> reduceDayMacroGoal(
    DateTime day, {
    double? carbsAmount,
    double? fatAmount,
    double? proteinAmount,
  }) async {
    log.fine('Reducing tracked day macro goals');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      if (carbsAmount != null) {
        updateDay.carbsGoal = (updateDay.carbsGoal ?? 0) - carbsAmount;
      }
      if (fatAmount != null) {
        updateDay.fatGoal = (updateDay.fatGoal ?? 0) - fatAmount;
      }
      if (proteinAmount != null) {
        updateDay.proteinGoal = (updateDay.proteinGoal ?? 0) - proteinAmount;
      }
      await updateDay.save();
    }
  }

  Future<void> addDayMacroTracked(
    DateTime day, {
    double? carbsAmount,
    double? fatAmount,
    double? proteinAmount,
  }) async {
    log.fine('Adding new tracked day macro');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      if (carbsAmount != null) {
        updateDay.carbsTracked = (updateDay.carbsTracked ?? 0) + carbsAmount;
      }
      if (fatAmount != null) {
        updateDay.fatTracked = (updateDay.fatTracked ?? 0) + fatAmount;
      }
      if (proteinAmount != null) {
        updateDay.proteinTracked =
            (updateDay.proteinTracked ?? 0) + proteinAmount;
      }
      await updateDay.save();
    }
  }

  Future<void> removeDayMacroTracked(
    DateTime day, {
    double? carbsAmount,
    double? fatAmount,
    double? proteinAmount,
  }) async {
    log.fine('Removing tracked day macro');
    final updateDay = await getTrackedDay(day);

    if (updateDay != null) {
      if (carbsAmount != null) {
        updateDay.carbsTracked = (updateDay.carbsTracked ?? 0) - carbsAmount;
      }
      if (fatAmount != null) {
        updateDay.fatTracked = (updateDay.fatTracked ?? 0) - fatAmount;
      }
      if (proteinAmount != null) {
        updateDay.proteinTracked =
            (updateDay.proteinTracked ?? 0) - proteinAmount;
      }
      await updateDay.save();
    }
  }

  // #173 (+follow-up): update the user-configured per-nutrient goal
  // columns for the given day. Each value is optional — pass null to
  // leave that column untouched, unless replacing all goals. The columns
  // remain nullable on disk, with null meaning "no override, use the
  // default reference". Units follow the convention documented on
  // TrackedDayDBO: g for fibre/satFat/sugars; mg for sodium, calcium,
  // iron, potassium, magnesium, B12; µg for vitamin D.
  Future<void> updateDayNutrientGoals(
    DateTime day, {
    double? fibreGoal,
    double? satFatGoal,
    double? sugarsGoal,
    double? sodiumGoal,
    double? calciumGoal,
    double? ironGoal,
    double? potassiumGoal,
    double? vitaminDGoal,
    double? vitaminB12Goal,
    double? magnesiumGoal,
    bool replaceAll = false,
  }) async {
    log.fine('Updating tracked day nutrient goals');
    final updateDay = await getTrackedDay(day);
    if (updateDay != null) {
      if (replaceAll || fibreGoal != null) {
        updateDay.fibreGoal = fibreGoal;
      }
      if (replaceAll || satFatGoal != null) {
        updateDay.satFatGoal = satFatGoal;
      }
      if (replaceAll || sugarsGoal != null) {
        updateDay.sugarsGoal = sugarsGoal;
      }
      if (replaceAll || sodiumGoal != null) {
        updateDay.sodiumGoal = sodiumGoal;
      }
      if (replaceAll || calciumGoal != null) {
        updateDay.calciumGoal = calciumGoal;
      }
      if (replaceAll || ironGoal != null) {
        updateDay.ironGoal = ironGoal;
      }
      if (replaceAll || potassiumGoal != null) {
        updateDay.potassiumGoal = potassiumGoal;
      }
      if (replaceAll || vitaminDGoal != null) {
        updateDay.vitaminDGoal = vitaminDGoal;
      }
      if (replaceAll || vitaminB12Goal != null) {
        updateDay.vitaminB12Goal = vitaminB12Goal;
      }
      if (replaceAll || magnesiumGoal != null) {
        updateDay.magnesiumGoal = magnesiumGoal;
      }
      await updateDay.save();
    }
  }

  Future<void> reconcileCaloriesAndMacrosTracked(
    DateTime day,
    double calories,
    double carbs,
    double fat,
    double protein,
  ) async {
    log.fine('Reconciling tracked day calories and macros from actual intakes');
    final updateDay = await getTrackedDay(day);
    if (updateDay != null) {
      updateDay.caloriesTracked = calories;
      updateDay.carbsTracked = carbs;
      updateDay.fatTracked = fat;
      updateDay.proteinTracked = protein;
      await updateDay.save();
    }
  }
}
