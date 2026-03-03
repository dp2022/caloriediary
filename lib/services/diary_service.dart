import '../data/repositories/daily_limit_repository.dart';
import '../data/repositories/diary_entry_repository.dart';
import '../data/repositories/ingredient_repository.dart';
import '../data/repositories/meal_repository.dart';
import '../models/daily_limit.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';
import '../utils/nutrient_calculator.dart';

class DiaryService {
  final IngredientRepository ingredientRepository;
  final MealRepository mealRepository;
  final DiaryEntryRepository diaryEntryRepository;
  final DailyLimitRepository dailyLimitRepository;

  DiaryService({
    required this.ingredientRepository,
    required this.mealRepository,
    required this.diaryEntryRepository,
    required this.dailyLimitRepository,
  });

  /// Logs consumption of an ingredient with snapshot of nutrients and day limit.
  Future<int> logIngredient({
    required DateTime date,
    required int ingredientId,
    required double amount,
    String? unitLabel,
  }) async {
    final ingredient = await ingredientRepository.findById(ingredientId);
    if (ingredient == null) {
      throw ArgumentError('Ingredient $ingredientId not found');
    }

    final unit = _resolveIngredientUnit(ingredient, unitLabel);
    final dayLimit = await _effectiveLimitForDate(date);

    return diaryEntryRepository.logIngredient(
      date: date,
      ingredient: ingredient,
      unit: unit,
      amount: amount,
      dayLimitKcalSnapshot: dayLimit?.kcal,
    );
  }

  /// Logs consumption of a meal; computes snapshot using ingredient macros and meal composition.
  Future<int> logMeal({
    required DateTime date,
    required int mealId,
    required double amount,
    String? unitLabel,
  }) async {
    final meal = await mealRepository.findById(mealId);
    if (meal == null) throw ArgumentError('Meal $mealId not found');

    final ingredientsMap = <int, Ingredient>{};
    for (final item in meal.items) {
      final ing = await ingredientRepository.findById(item.ingredientId);
      if (ing != null) {
        ingredientsMap[item.ingredientId] = ing;
      }
    }

    final mealUnit = _resolveMealUnit(meal, unitLabel);
    final per100 = NutrientCalculator.mealPer100Snapshot(meal, ingredientsMap);
    if (per100 == null) {
      throw StateError('Cannot compute meal snapshot without ingredients');
    }

    final factor = _amountFactor(
      amount,
      mealUnit?.grams,
      mealUnit?.milliliters,
    );
    final snapshot = per100.scaled(factor);
    final dayLimit = await _effectiveLimitForDate(date);

    return diaryEntryRepository.logMeal(
      date: date,
      meal: meal,
      unit: mealUnit,
      amount: amount,
      snapshot: snapshot,
      dayLimitKcalSnapshot: dayLimit?.kcal,
    );
  }

  Future<void> updateEntryAmount({
    required int entryId,
    required double amount,
  }) {
    return diaryEntryRepository.updateAmount(id: entryId, amount: amount);
  }

  Future<void> deleteEntry({required int entryId}) {
    return diaryEntryRepository.delete(entryId);
  }

  Future<void> updateEntryIngredient({
    required int entryId,
    required int ingredientId,
    required double amount,
    String? unitLabel,
    int? dayLimitSnapshot,
    required DateTime entryDate,
  }) async {
    final ingredient = await ingredientRepository.findById(ingredientId);
    if (ingredient == null) {
      throw ArgumentError('Ingredient $ingredientId not found');
    }
    final unit = _resolveIngredientUnit(ingredient, unitLabel);
    final limit =
        dayLimitSnapshot ?? (await _effectiveLimitForDate(entryDate))?.kcal;
    await diaryEntryRepository.updateIngredientEntry(
      id: entryId,
      ingredient: ingredient,
      unit: unit,
      amount: amount,
      dayLimitKcalSnapshot: limit,
    );
  }

  Future<void> updateEntryMeal({
    required int entryId,
    required int mealId,
    required double amount,
    String? unitLabel,
    int? dayLimitSnapshot,
    required DateTime entryDate,
  }) async {
    final meal = await mealRepository.findById(mealId);
    if (meal == null) {
      throw ArgumentError('Meal $mealId not found');
    }

    final ingredientsMap = <int, Ingredient>{};
    for (final item in meal.items) {
      final ing = await ingredientRepository.findById(item.ingredientId);
      if (ing != null) {
        ingredientsMap[item.ingredientId] = ing;
      }
    }

    final mealUnit = _resolveMealUnit(meal, unitLabel);
    final per100 = NutrientCalculator.mealPer100Snapshot(meal, ingredientsMap);
    if (per100 == null) {
      throw StateError('Cannot compute meal snapshot without ingredients');
    }

    final factor = _amountFactor(
      amount,
      mealUnit?.grams,
      mealUnit?.milliliters,
    );
    final snapshot = per100.scaled(factor);
    final limit =
        dayLimitSnapshot ?? (await _effectiveLimitForDate(entryDate))?.kcal;

    await diaryEntryRepository.updateMealEntry(
      id: entryId,
      meal: meal,
      unit: mealUnit,
      amount: amount,
      snapshot: snapshot,
      dayLimitKcalSnapshot: limit,
    );
  }

  IngredientUnit? _resolveIngredientUnit(Ingredient ingredient, String? label) {
    if (label == null) {
      return _firstOrDefault(ingredient.units, (u) => u.isDefault);
    } else {
      return _firstOrDefault(ingredient.units, (u) => u.label == label);
    }
  }

  MealUnit? _resolveMealUnit(Meal meal, String? label) {
    if (label == null) {
      return _firstOrDefault(meal.units, (u) => u.isDefault);
    } else {
      return _firstOrDefault(meal.units, (u) => u.label == label);
    }
  }

  Future<DailyLimit?> _effectiveLimitForDate(DateTime date) async {
    return dailyLimitRepository.findByDate(date);
  }

  double _amountFactor(double amount, double? gramsPerUnit, double? mlPerUnit) {
    final resolvedGrams = _resolveEntryGrams(amount, gramsPerUnit);
    final resolvedMl = _resolveEntryMl(amount, mlPerUnit);

    if (resolvedGrams != null && resolvedGrams > 0) {
      return resolvedGrams / 100.0;
    }
    if (resolvedMl != null && resolvedMl > 0) {
      return resolvedMl / 100.0;
    }
    return amount / 100.0;
  }

  double? _resolveEntryGrams(double amount, double? gramsPerUnit) {
    if (gramsPerUnit != null && gramsPerUnit > 0) {
      if (gramsPerUnit == 100) return amount;
      return gramsPerUnit * amount;
    }
    return null;
  }

  double? _resolveEntryMl(double amount, double? mlPerUnit) {
    if (mlPerUnit != null && mlPerUnit > 0) {
      if (mlPerUnit == 100) return amount;
      return mlPerUnit * amount;
    }
    return null;
  }

  T? _firstOrDefault<T>(List<T> items, bool Function(T) predicate) {
    for (final item in items) {
      if (predicate(item)) return item;
    }
    return items.isNotEmpty ? items.first : null;
  }
}
