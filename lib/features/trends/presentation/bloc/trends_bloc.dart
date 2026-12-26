import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:opennutritracker/features/trends/presentation/trends_calc.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/utils/calc/calendar_day_calc.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/features/trends/domain/weekly_nutrients.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/body_measurement_log_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_body_measurement_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';

part 'trends_event.dart';
part 'trends_state.dart';

class TrendsBloc extends Bloc<TrendsEvent, TrendsState> {
  final GetTrackedDayUsecase _getTrackedDayUsecase;
  final GetWeightLogUsecase _getWeightLogUsecase;
  final GetUserUsecase _getUserUsecase;
  final GetConfigUsecase _getConfigUsecase;
  final GetWaterIntakeUsecase _getWaterIntakeUsecase;
  final GetBodyMeasurementLogUsecase _getBodyMeasurementLogUsecase;

  final IntakeRepository intakeRepository;

  int _rangeDays = 7;

  /// Keep the selected range while settings refresh the visible charts.
  void refresh() => add(LoadTrendsEvent(rangeDays: _rangeDays));

  TrendsBloc(
    this._getTrackedDayUsecase,
    this._getWeightLogUsecase,
    this._getUserUsecase,
    this._getConfigUsecase,
    this._getWaterIntakeUsecase,
    this._getBodyMeasurementLogUsecase, {
    required this.intakeRepository,
  }) : super(const TrendsInitial()) {
    on<LoadTrendsEvent>((event, emit) async {
      _rangeDays = event.rangeDays;
      emit(const TrendsLoading());
      try {
        final config = await _getConfigUsecase.getConfig();
        final offset = config.dayStartOffsetTotalMinutes;
        final now = DayBoundaryCalc.clock();
        final today = DayBoundaryCalc.logicalDayOfMinutes(now, offset);
        final calendarToday = DateTime(now.year, now.month, now.day);
        // Today's tracked day is stamped with the time it was created, so the
        // range end must cover the whole day or today drops out of the result
        // (the range filter is inclusive but compares against this instant).
        final endOfToday = DateTime(
          today.year,
          today.month,
          today.day,
          23,
          59,
          59,
          999,
          999,
        );
        // rangeDays 0 is the "All" chip: pull a wide window and let the actual
        // span fall out of the earliest data point below.
        final isAll = event.rangeDays == 0;
        final fetchDays = isAll ? 3650 : event.rangeDays;
        final start = CalendarDayCalc.addDays(today, 1 - fetchDays);
        final goalDays = await _getTrackedDayUsecase.getTrackedDaysByRange(
          start,
          endOfToday,
        );
        // The full weight history; the chart windows it for display. This
        // mirrors the weight-history screen, so a reading from weeks ago
        // still shows once the range is wide enough to include it.
        final weight = await _getWeightLogUsecase.getAllEntries();
        weight.sort((a, b) => a.date.compareTo(b.date));
        final measurements = await _getBodyMeasurementLogUsecase
            .getAllEntries();
        measurements.sort((a, b) => a.date.compareTo(b.date));
        final user = await _getUserUsecase.getUserData();

        // The chart window and cached calorie totals cannot tell us which
        // days actually have a food entry. Read the active profile once.
        final intakes = await intakeRepository.getAllIntakesDBO();
        final foodDays = <DateTime>{};
        final foodByDay = <DateTime, DailyFoodTotals>{};
        final weekStart = CalendarDayCalc.addDays(today, -6);
        final thisWeek = <IntakeEntity>[];
        for (final intake in intakes) {
          if (!intake.amount.isFinite || intake.amount <= 0) continue;
          final day = DayBoundaryCalc.logicalDayOfEntry(
            intake.dateTime,
            offset,
          );
          if (day.isAfter(today)) continue;
          foodDays.add(day);
          if (day.isBefore(start) && day.isBefore(weekStart)) continue;
          final item = IntakeEntity.fromIntakeDBO(intake);
          if (!day.isBefore(weekStart)) thisWeek.add(item);
          if (day.isBefore(start)) continue;

          // Old tracked-day counters can combine multiple dates or be absent
          // altogether. Total the same snapshots as Today, keeping historical
          // goal rows separate. Reading a chart never changes stored history.
          final previous = foodByDay[day];
          foodByDay[day] = (
            kcal: (previous?.kcal ?? 0) + item.totalKcal,
            carbs: (previous?.carbs ?? 0) + item.totalCarbsGram,
            fat: (previous?.fat ?? 0) + item.totalFatsGram,
            protein: (previous?.protein ?? 0) + item.totalProteinsGram,
          );
        }
        final weeklyNutrients = WeeklyNutrients.calculate(
          thisWeek,
          endDay: today,
          offsetMinutes: offset,
        );

        // Water totalled per diary day; the card fills missing days with 0.
        final waterEntries = await _getWaterIntakeUsecase.getAllEntries();
        final waterByDay = <DateTime, int>{};
        for (final e in waterEntries) {
          final d = DayBoundaryCalc.logicalDayOfMinutes(e.dateTime, offset);
          waterByDay[d] = (waterByDay[d] ?? 0) + e.amountMl;
        }

        // For a fixed chip the window is the chip; for "All" it stretches back
        // to exactly the earliest data point (across days, weight, and water)
        // so the charts begin at the first entry rather than padding empty
        // days in front of it. A 2-day floor keeps a single entry renderable.
        int windowDays;
        if (!isAll) {
          windowDays = event.rangeDays;
        } else {
          // Weight and body measurements use calendar dates. Before the
          // diary rolls over, All still needs their first day on the plot.
          DateTime? earliest;
          final shift = CalendarDayCalc.daysBetween(today, calendarToday);
          void consider(DateTime d) {
            if (earliest == null || d.isBefore(earliest!)) earliest = d;
          }

          for (final day in foodByDay.keys) {
            consider(day);
          }
          for (final d in goalDays) {
            consider(DateTime(d.day.year, d.day.month, d.day.day));
          }
          for (final w in weight) {
            consider(CalendarDayCalc.addDays(w.date, -shift));
          }
          for (final measurement in measurements) {
            consider(CalendarDayCalc.addDays(measurement.date, -shift));
          }
          // Hidden water must not stretch the charts that are shown.
          if (config.showWaterTracking) {
            for (final k in waterByDay.keys) {
              consider(k);
            }
          }
          windowDays = earliest == null
              ? 30 // no data yet: a sensible empty-chart width
              : (CalendarDayCalc.daysBetween(earliest!, today) + 1).clamp(
                  2,
                  3650,
                );
        }

        emit(
          TrendsLoaded(
            logicalToday: today,
            usesImperialFoodUnits: config.usesImperialFoodUnits,
            weeklyNutrients: weeklyNutrients,
            nutrientVisibility: config.nutrientPanelVisibility,
            rangeDays: event.rangeDays,
            windowDays: windowDays,
            goalDays: goalDays,
            foodByDay: Map.unmodifiable(foodByDay),
            foodStreak: streakStats(foodDays, today),
            dayStartOffsetMinutes: offset,
            weight: weight,
            measurements: measurements,
            bodyWeightUnit: config.bodyWeightUnit,
            usesImperialLengthUnits: config.usesImperialHeightUnits,
            weightCorridorLowerKg:
                config.weightCorridorLowerKg ?? user.weightKG,
            weightCorridorUpperKg:
                config.weightCorridorUpperKg ?? user.weightKG,
            waterByDay: waterByDay,
            waterGoalMl: config.effectiveDailyWaterGoalMl(
              user.gender,
              caloriesProfile: user.caloriesProfile,
            ),
            showWaterTracking: config.showWaterTracking,
          ),
        );
      } catch (e) {
        emit(TrendsFailed(e.toString()));
      }
    }, transformer: restartable());
  }
}
