import '../models/ingredient.dart';
import '../models/meal.dart';
import '../models/nutrients.dart';

class NutrientCalculator {
  static Nutrients fromIngredientAmount({
    required Ingredient ingredient,
    required double amount,
    IngredientUnit? unit,
  }) {
    final base = ingredient.per100;
    final double? grams = _resolveGrams(ingredient, amount, unit);
    final double? milliliters = _resolveMilliliters(ingredient, amount, unit);

    // Use grams or milliliters to derive factor; fallback to amount/100 for count units not tied to mass/volume.
    final double factor = _factorFrom(grams, milliliters, amount);
    return base.scaled(factor);
  }

  static Nutrients? mealPer100Snapshot(
    Meal meal,
    Map<int, Ingredient> ingredientLookup, {
    Map<int, IngredientUnit>? unitLookup,
  }) {
    double factorSum = 0;
    Nutrients? total;

    for (final item in meal.items) {
      final ingredient = ingredientLookup[item.ingredientId];
      if (ingredient == null) continue;

      final unit = unitLookup != null && item.ingredientUnitId != null
          ? unitLookup[item.ingredientUnitId!]
          : null;

      final grams =
          item.grams ??
          unit?.grams ??
          (ingredient.baseUnit == BaseUnitType.weight ? item.quantity : null);
      final ml =
          item.milliliters ??
          unit?.milliliters ??
          (ingredient.baseUnit == BaseUnitType.volume ? item.quantity : null);

      final nutrient = fromIngredientAmount(
        ingredient: ingredient,
        amount: item.quantity,
        unit: unit,
      );

      total = total == null ? nutrient : _sum(total, nutrient);
      factorSum += _factorFrom(grams, ml, item.quantity);
    }

    if (total == null) return null;
    final divisorFactor = factorSum == 0 ? 1 : factorSum;
    return total.scaled(1 / divisorFactor);
  }

  static double? _resolveGrams(
    Ingredient ingredient,
    double amount,
    IngredientUnit? unit,
  ) {
    if (unit?.grams != null && unit!.grams! > 0) {
      if (unit.grams == 100) return amount;
      return unit.grams! * amount;
    }
    if (ingredient.baseUnit == BaseUnitType.weight) return amount;
    return null;
  }

  static double? _resolveMilliliters(
    Ingredient ingredient,
    double amount,
    IngredientUnit? unit,
  ) {
    if (unit?.milliliters != null && unit!.milliliters! > 0) {
      if (unit.milliliters == 100) return amount;
      return unit.milliliters! * amount;
    }
    if (ingredient.baseUnit == BaseUnitType.volume) return amount;
    return null;
  }

  static double _factorFrom(double? grams, double? ml, double amount) {
    if (grams != null && grams > 0) return grams / 100.0;
    if (ml != null && ml > 0) return ml / 100.0;
    return amount / 100.0;
  }

  static Nutrients _sum(Nutrients a, Nutrients b) {
    return Nutrients(
      energyKcal: a.energyKcal + b.energyKcal,
      energyKj: a.energyKj + b.energyKj,
      fat: a.fat + b.fat,
      saturatedFat: a.saturatedFat + b.saturatedFat,
      carbs: a.carbs + b.carbs,
      sugars: a.sugars + b.sugars,
      fiber: a.fiber + b.fiber,
      protein: a.protein + b.protein,
      salt: a.salt + b.salt,
    );
  }
}
