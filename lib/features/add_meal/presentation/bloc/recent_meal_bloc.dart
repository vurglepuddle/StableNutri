import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';

part 'recent_meal_event.dart';

part 'recent_meal_state.dart';

class RecentMealBloc extends Bloc<RecentMealEvent, RecentMealState> {
  final log = Logger('RecentMealBloc');

  RecentMealBloc(GetIntakeUsecase intakes, GetConfigUsecase config)
    : this.fromSource((event, offset) async {
        final day = event.day;
        final recent = await intakes.getRecentIntake(
          preferredType: event.intakeType,
          referenceDay: day == null
              ? null
              : DayBoundaryCalc.logicalDayOfEntry(day, offset),
          dayStartOffsetMinutes: offset,
        );
        return [for (final intake in recent) intake.meal];
      }, config);

  /// The ingredient picker can include the shared recipe library without
  /// changing which foods appear when adding an intake to the diary.
  RecentMealBloc.fromSource(
    Future<List<MealEntity>> Function(LoadRecentMealEvent event, int offset)
    load,
    GetConfigUsecase getConfig,
  ) : super(RecentMealInitial()) {
    on<LoadRecentMealEvent>((event, emit) async {
      emit(RecentMealLoadingState());
      try {
        final config = await getConfig.getConfig();
        if (emit.isDone) return;
        final offset = DayBoundaryCalc.totalMinutesOf(
          config.dayStartOffsetHours,
          config.dayStartOffsetMinutes,
        );
        final meals = await load(event, offset);
        if (emit.isDone) return;
        final query = event.searchString.trim().toLowerCase();
        emit(
          RecentMealLoadedState(
            recentMeals: query.isEmpty
                ? meals
                : meals
                      .where(
                        (meal) =>
                            (meal.name?.toLowerCase().contains(query) ??
                                false) ||
                            (meal.brands?.toLowerCase().contains(query) ??
                                false),
                      )
                      .toList(),
            usesImperialUnits: config.usesImperialFoodUnits,
          ),
        );
      } catch (error) {
        if (emit.isDone) return;
        log.severe(error);
        emit(RecentMealFailedState());
      }
    }, transformer: restartable());
  }
}
