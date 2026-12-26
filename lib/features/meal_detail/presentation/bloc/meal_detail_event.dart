part of 'meal_detail_bloc.dart';

abstract class MealDetailEvent extends Equatable {
  const MealDetailEvent();
}

class UpdateKcalEvent extends MealDetailEvent {
  final MealEntity meal;
  final double? totalCarbs;
  final double? totalFat;
  final double? totalProtein;
  final String? totalQuantity;
  final String? selectedUnit;
  final double? exactAmount;

  const UpdateKcalEvent({
    required this.meal,
    this.totalCarbs,
    this.totalFat,
    this.totalProtein,
    this.totalQuantity,
    this.selectedUnit,
    this.exactAmount,
  });

  @override
  List<Object?> get props => [
    meal,
    totalCarbs,
    totalFat,
    totalProtein,
    totalQuantity,
    selectedUnit,
    exactAmount,
  ];
}

class LoadDailyTotalsEvent extends MealDetailEvent {
  final DateTime day;
  final String? editingId;

  const LoadDailyTotalsEvent(this.day, {this.editingId});

  @override
  List<Object?> get props => [day, editingId];
}

/// Keep a selected remote food in the local Library and fetch the full OFF
/// record when needed for serving options and micronutrients. Saved full
/// records take precedence, including user corrections.
class HydrateMealEvent extends MealDetailEvent {
  final MealEntity meal;

  const HydrateMealEvent(this.meal);

  @override
  List<Object?> get props => [meal];
}
