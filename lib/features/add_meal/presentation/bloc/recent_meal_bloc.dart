import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';

part 'recent_meal_event.dart';

part 'recent_meal_state.dart';

class RecentMealBloc extends Bloc<RecentMealEvent, RecentMealState> {
  final log = Logger('RecentMealBloc');

  final GetIntakeUsecase _getIntakeUsecase;
  final GetConfigUsecase _getConfigUsecase;

  RecentMealBloc(this._getIntakeUsecase, this._getConfigUsecase)
    : super(RecentMealInitial()) {
    on<LoadRecentMealEvent>((event, emit) async {
      emit(RecentMealLoadingState());
      try {
        final config = await _getConfigUsecase.getConfig();
        final offset = DayBoundaryCalc.totalMinutesOf(
          config.dayStartOffsetHours,
          config.dayStartOffsetMinutes,
        );
        final day = event.day;
        final recentIntake = await _getIntakeUsecase.getRecentIntake(
          preferredType: event.intakeType,
          referenceDay: day == null
              ? null
              : DayBoundaryCalc.logicalDayOfEntry(day, offset),
          dayStartOffsetMinutes: offset,
        );
        final searchString = (event.searchString).trim().toLowerCase();

        if (searchString.isEmpty) {
          emit(
            RecentMealLoadedState(
              recentMeals: recentIntake.map((intake) => intake.meal).toList(),
              usesImperialUnits: config.usesImperialFoodUnits,
            ),
          );
        } else {
          emit(
            RecentMealLoadedState(
              recentMeals: recentIntake
                  .where(matchesSearchString(searchString))
                  .map((intake) => intake.meal)
                  .toList(),
              usesImperialUnits: config.usesImperialFoodUnits,
            ),
          );
        }
      } catch (error) {
        log.severe(error);
        emit(RecentMealFailedState());
      }
    }, transformer: restartable());
  }

  bool Function(IntakeEntity) matchesSearchString(String searchString) {
    return (intake) =>
        (intake.meal.name?.toLowerCase().contains(searchString) ?? false) ||
        (intake.meal.brands?.toLowerCase().contains(searchString) ?? false);
  }
}
