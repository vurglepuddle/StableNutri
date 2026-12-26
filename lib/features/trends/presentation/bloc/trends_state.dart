part of 'trends_bloc.dart';

abstract class TrendsState extends Equatable {
  const TrendsState();

  @override
  List<Object?> get props => [];
}

class TrendsInitial extends TrendsState {
  const TrendsInitial();
}

class TrendsLoading extends TrendsState {
  const TrendsLoading();
}

/// Actual logged food per logical diary day, independent of saved targets.
typedef DailyFoodTotals = ({
  double kcal,
  double carbs,
  double fat,
  double protein,
});

class TrendsLoaded extends TrendsState {
  final DateTime logicalToday;
  final bool usesImperialFoodUnits;
  final WeeklyNutrients? weeklyNutrients;
  final Map<String, bool> nutrientVisibility;
  final int rangeDays; // the selected range chip: 7, 30, 90, or 0 for "All"
  final int windowDays; // effective span the charts plot over (resolved "All")
  final List<TrackedDayEntity> goalDays;
  final Map<DateTime, DailyFoodTotals> foodByDay;
  final FoodStreak foodStreak;
  final int dayStartOffsetMinutes;
  final List<WeightLogEntity> weight; // full weight history, windowed in the UI
  final List<BodyMeasurementLogEntity> measurements;
  final BodyWeightUnit bodyWeightUnit;
  final bool usesImperialLengthUnits;
  final double weightCorridorLowerKg;
  final double weightCorridorUpperKg;
  final Map<DateTime, int> waterByDay; // ml logged per diary day
  final int waterGoalMl;
  final bool showWaterTracking;

  const TrendsLoaded({
    required this.logicalToday,
    required this.usesImperialFoodUnits,
    this.weeklyNutrients,
    this.nutrientVisibility = const {},
    required this.rangeDays,
    required this.windowDays,
    required this.goalDays,
    required this.foodByDay,
    required this.foodStreak,
    required this.dayStartOffsetMinutes,
    required this.weight,
    required this.measurements,
    required this.bodyWeightUnit,
    required this.usesImperialLengthUnits,
    required this.weightCorridorLowerKg,
    required this.weightCorridorUpperKg,
    required this.waterByDay,
    required this.waterGoalMl,
    this.showWaterTracking = true,
  });

  @override
  List<Object?> get props => [
    logicalToday,
    usesImperialFoodUnits,
    rangeDays,
    windowDays,
    goalDays,
    foodByDay,
    foodStreak,
    dayStartOffsetMinutes,
    weight,
    measurements,
    bodyWeightUnit,
    usesImperialLengthUnits,
    weightCorridorLowerKg,
    weightCorridorUpperKg,
    waterByDay,
    waterGoalMl,
    showWaterTracking,
    weeklyNutrients,
    nutrientVisibility,
  ];
}

class TrendsFailed extends TrendsState {
  final String message;

  const TrendsFailed(this.message);

  @override
  List<Object?> get props => [message];
}
