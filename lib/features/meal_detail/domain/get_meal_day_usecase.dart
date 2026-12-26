import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';

/// The preview and duplicate warning use the entries Today actually lists.
/// A tracked-day row can be missing or stale, especially after changing the
/// diary boundary. Reading an entry screen must not change the diary.
class GetMealDayUsecase {
  final GetConfigUsecase _config;
  final IntakeRepository _intakes;

  GetMealDayUsecase(this._config, this._intakes);

  Future<List<IntakeEntity>> _read(
    DateTime entry,
    IntakeTypeEntity? type,
  ) async {
    final config = await _config.getConfig();
    final day = DayBoundaryCalc.logicalDayOfEntry(
      entry,
      config.dayStartOffsetTotalMinutes,
    );
    return _intakes.getIntakeByDateAndType(
      type,
      day,
      dayStartOffsetHours: config.dayStartOffsetHours,
      dayStartOffsetMinutes: config.dayStartOffsetMinutes,
    );
  }

  Future<double> consumed(DateTime entry, {String? excludingId}) async {
    final intakes = await _read(entry, null);
    return intakes
        .where((intake) => intake.id != excludingId)
        .fold<double>(0, (total, intake) => total + intake.totalKcal);
  }

  Future<bool> contains(
    DateTime entry,
    IntakeTypeEntity type,
    MealEntity meal,
  ) async {
    final intakes = await _read(entry, type);
    final code = meal.code?.trim() ?? '';
    final name = meal.name?.trim().toLowerCase() ?? '';
    final customKey = IntakeDataSource.sameFoodKey(
      MealDBO.fromMealEntity(meal),
    );
    return intakes.any((intake) {
      final other = intake.meal;
      if (meal.source != other.source) return false;
      final otherCode = other.code?.trim() ?? '';
      if (code.isNotEmpty && code == otherCode) return true;
      // Lifesum assigns each portion its own code. Use the same comparison
      // as Recent for these and for custom foods lacking a product ID.
      if (customKey != null &&
          (code.isEmpty ||
              otherCode.isEmpty ||
              (code.startsWith('lifesum-meal-') &&
                  otherCode.startsWith('lifesum-meal-')))) {
        return customKey ==
            IntakeDataSource.sameFoodKey(MealDBO.fromMealEntity(other));
      }
      // A shared name cannot override distinct product IDs. Never compare
      // missing codes or empty names as if they identified a product.
      return code.isEmpty &&
          otherCode.isEmpty &&
          name.isNotEmpty &&
          name == other.name?.trim().toLowerCase() &&
          meal.brands?.trim().toLowerCase() ==
              other.brands?.trim().toLowerCase();
    });
  }
}
