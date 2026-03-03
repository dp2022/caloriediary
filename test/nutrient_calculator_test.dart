import 'package:caloriediary/models/ingredient.dart';
import 'package:caloriediary/models/meal.dart';
import 'package:caloriediary/models/nutrients.dart';
import 'package:caloriediary/utils/nutrient_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NutrientCalculator.fromIngredientAmount', () {
    final ingredient = Ingredient(
      id: 1,
      name: 'Test Ingredient',
      baseUnit: BaseUnitType.weight,
      per100: const Nutrients(
        energyKcal: 200,
        energyKj: 840,
        fat: 10,
        saturatedFat: 2,
        carbs: 20,
        sugars: 5,
        fiber: 3,
        protein: 7,
        salt: 0.5,
      ),
      units: const [
        IngredientUnit(
          id: 1,
          label: '100g',
          unitType: IngredientUnitType.weight,
          grams: 100,
          isDefault: true,
        ),
        IngredientUnit(
          id: 2,
          label: 'Piece',
          unitType: IngredientUnitType.count,
          grams: 50,
        ),
      ],
    );

    test('scales by grams when unit provides grams', () {
      final unit = ingredient.units[0];
      final result = NutrientCalculator.fromIngredientAmount(
        ingredient: ingredient,
        amount: 150,
        unit: unit,
      );
      expect(result.energyKcal, closeTo(300, 0.001));
      expect(result.carbs, closeTo(30, 0.001));
    });

    test('scales by grams from count unit weight', () {
      final unit = ingredient.units[1];
      final result = NutrientCalculator.fromIngredientAmount(
        ingredient: ingredient,
        amount: 2,
        unit: unit,
      );
      // 2 pieces * 50g each = 100g of product => equals per100 values.
      expect(result.energyKcal, closeTo(200, 0.001));
      expect(result.fat, closeTo(10, 0.001));
    });
  });

  group('NutrientCalculator.mealPer100Snapshot', () {
    final ingredientA = Ingredient(
      id: 1,
      name: 'A',
      baseUnit: BaseUnitType.weight,
      per100: const Nutrients(
        energyKcal: 100,
        energyKj: 420,
        fat: 5,
        saturatedFat: 1,
        carbs: 10,
        sugars: 2,
        fiber: 1,
        protein: 3,
        salt: 0.2,
      ),
      units: const [
        IngredientUnit(
          id: 10,
          label: '100g',
          unitType: IngredientUnitType.weight,
          grams: 100,
          isDefault: true,
        ),
      ],
    );

    final ingredientB = Ingredient(
      id: 2,
      name: 'B',
      baseUnit: BaseUnitType.weight,
      per100: const Nutrients(
        energyKcal: 300,
        energyKj: 1260,
        fat: 15,
        saturatedFat: 3,
        carbs: 30,
        sugars: 6,
        fiber: 2,
        protein: 9,
        salt: 0.4,
      ),
      units: const [
        IngredientUnit(
          id: 20,
          label: '100g',
          unitType: IngredientUnitType.weight,
          grams: 100,
          isDefault: true,
        ),
      ],
    );

    final meal = Meal(
      id: 1,
      name: 'Meal Test',
      items: const [
        MealItem(
          ingredientId: 1,
          ingredientUnitId: 10,
          quantity: 100,
          grams: 100,
        ),
        MealItem(
          ingredientId: 2,
          ingredientUnitId: 20,
          quantity: 50,
          grams: 50,
        ),
      ],
      units: const [MealUnit(label: '100g', grams: 100, isDefault: true)],
    );

    test('computes per100 snapshot from components', () {
      final snapshot = NutrientCalculator.mealPer100Snapshot(meal, {
        1: ingredientA,
        2: ingredientB,
      });
      expect(snapshot, isNotNull);
      expect(snapshot!.energyKcal, closeTo(166.66, 0.5));
      // Rough expected: (100kcal*1 + 300kcal*0.5) / 1.5 = 166.66
      expect(snapshot.fat, closeTo((5 + 7.5) / 1.5, 0.1));
    });

    test('computes per100 snapshot for mixed weights totaling 400g', () {
      final meal = Meal(
        id: 2,
        name: 'Mixed Weights',
        items: const [
          MealItem(
            ingredientId: 1,
            ingredientUnitId: 10,
            quantity: 250,
            grams: 250,
          ),
          MealItem(
            ingredientId: 2,
            ingredientUnitId: 20,
            quantity: 150,
            grams: 150,
          ),
        ],
        units: const [MealUnit(label: '100g', grams: 100, isDefault: true)],
      );

      final snapshot = NutrientCalculator.mealPer100Snapshot(
        meal,
        {1: ingredientA, 2: ingredientB},
      );
      expect(snapshot, isNotNull);
      // (100kcal*2.5 + 300kcal*1.5) / 4 = 175 kcal per 100g
      expect(snapshot!.energyKcal, closeTo(175, 0.1));
    });

    test('computes per100 snapshot for mixed grams and milliliters', () {
      final liquid = Ingredient(
        id: 3,
        name: 'Milk',
        baseUnit: BaseUnitType.volume,
        per100: const Nutrients(
          energyKcal: 60,
          energyKj: 252,
          fat: 3,
          saturatedFat: 2,
          carbs: 5,
          sugars: 5,
          fiber: 0,
          protein: 3,
          salt: 0.1,
        ),
        units: const [
          IngredientUnit(
            id: 30,
            label: '100ml',
            unitType: IngredientUnitType.volume,
            milliliters: 100,
            isDefault: true,
          ),
        ],
      );

      final meal = Meal(
        id: 3,
        name: 'Cereal',
        items: const [
          MealItem(
            ingredientId: 1,
            ingredientUnitId: 10,
            quantity: 200,
            grams: 200,
          ),
          MealItem(
            ingredientId: 3,
            ingredientUnitId: 30,
            quantity: 100,
            milliliters: 100,
          ),
        ],
        units: const [MealUnit(label: 'bowl', grams: 300, isDefault: true)],
      );

      final snapshot = NutrientCalculator.mealPer100Snapshot(
        meal,
        {
          1: ingredientA,
          3: liquid,
        },
        unitLookup: {
          10: ingredientA.units.first,
          30: liquid.units.first,
        },
      );

      expect(snapshot, isNotNull);
      // (100kcal*2 + 60kcal*1) / 3 = 86.67 kcal per 100g/ml
      expect(snapshot!.energyKcal, closeTo(86.67, 0.1));
    });
  });
}
