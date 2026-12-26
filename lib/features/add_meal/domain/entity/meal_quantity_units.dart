import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';

/// One source for selectable unit IDs and selection reconciliation. Labels
/// never serve as IDs, and external/saved units are canonicalized on entry.
class MealQuantityUnits {
  MealQuantityUnits(this.meal, {this.forRecipe = false});

  final MealEntity meal;
  final bool forRecipe;

  static String canonical(String? unit) {
    final value = unit?.trim().toLowerCase() ?? '';
    return value == 'fl oz' ? 'fl.oz' : value;
  }

  List<String> get values => [
    if (meal.scalableServingQuantity != null) 'serving',
    if (!meal.isLiquid) ...['g', if (forRecipe) 'kg', 'oz'],
    if (!meal.isSolid) ...['ml', if (forRecipe) 'l', 'fl.oz'],
    if (!forRecipe) 'g/ml',
  ];

  String get baseUnit => meal.isLiquid ? 'ml' : 'g';

  String defaultUnit({bool imperial = false}) {
    if (meal.scalableServingQuantity != null) return 'serving';
    if (meal.isLiquid) return imperial ? 'fl.oz' : 'ml';
    if (meal.isSolid || forRecipe) return imperial ? 'oz' : 'g';
    return 'g/ml';
  }

  /// The quantity used for both the nutrition calculation and storage.
  double? toBase(String unit, String amount) {
    final quantity = double.tryParse(amount.replaceAll(',', '.'));
    if (quantity == null || !quantity.isFinite || quantity <= 0) return null;
    final converted = ComputeRecipeNutritionUseCase().convertAmountToGrams(
      amount: quantity,
      unit: canonical(unit),
      servingQuantityG: meal.scalableServingQuantity,
    );
    return converted != null && converted.isFinite && converted > 0
        ? converted
        : null;
  }

  /// Round only the picker text. Keep [base] for later conversions and Save.
  String displayAmount(double base, String unit) {
    final perUnit = toBase(unit, '1');
    if (perUnit == null || !base.isFinite || base <= 0) return '';
    final amount = base / perUnit;
    if (!amount.isFinite || amount <= 0) return '';
    // A very small fraction of a large serving must never display as zero.
    if (amount < 0.005) return amount.toStringAsPrecision(2);
    return amount.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Preserve a valid selection. If metadata removed the selected unit,
  /// convert its amount to the new base unit using the previous snapshot.
  /// An unconvertible saved unit requires a new amount, never a guessed one.
  ({String unit, String amount}) reconcile(
    String? unit,
    String amount, {
    MealEntity? previousMeal,
  }) {
    final normalized = canonical(unit);
    if (values.contains(normalized)) return (unit: normalized, amount: amount);
    final converted = MealQuantityUnits(
      previousMeal ?? meal,
    ).toBase(normalized, amount);
    return (unit: baseUnit, amount: converted?.toString() ?? '');
  }
}
