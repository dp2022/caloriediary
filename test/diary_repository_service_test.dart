import 'package:caloriediary/data/db/migrations.dart';
import 'package:caloriediary/data/repositories/daily_limit_repository.dart';
import 'package:caloriediary/data/repositories/diary_entry_repository.dart';
import 'package:caloriediary/data/repositories/ingredient_repository.dart';
import 'package:caloriediary/data/repositories/meal_repository.dart';
import 'package:caloriediary/models/daily_limit.dart';
import 'package:caloriediary/models/ingredient.dart';
import 'package:caloriediary/models/meal.dart';
import 'package:caloriediary/models/nutrients.dart';
import 'package:caloriediary/services/diary_service.dart';
import 'package:caloriediary/utils/date_formats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('DiaryEntryRepository', () {
    late Database db;
    late DiaryEntryRepository repo;

    setUp(() {
      db = sqlite3.openInMemory();
      db.execute('PRAGMA foreign_keys = OFF;');
      _applyMigrations(db);
      repo = DiaryEntryRepository(db);
    });

    tearDown(() {
      db.dispose();
    });

    test('logs ingredient using local day and UTC timestamp', () async {
      final ingredient = Ingredient(
        id: 1,
        name: 'Test',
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
            label: 'Piece',
            unitType: IngredientUnitType.count,
            grams: 50,
          ),
        ],
      );

      final date = DateTime(2024, 10, 5, 23, 30); // late local time
      final id = await repo.logIngredient(
        date: date,
        ingredient: ingredient,
        unit: ingredient.units.first,
        amount: 2, // 2 pieces * 50g = 100g => 200 kcal
        dayLimitKcalSnapshot: 1800,
      );

      final rows = db.select('SELECT * FROM diary_entries WHERE id = ?', [id]);
      expect(rows, isNotEmpty);
      final row = rows.first;
      expect(row['entry_date'], isoDate(startOfLocalDay(date)));
      expect(row['local_date'], isoDate(startOfLocalDay(date)));

      final entryDateTimeUtc = DateTime.parse(
        row['entry_datetime_utc'] as String,
      );
      expect(entryDateTimeUtc.isUtc, isTrue);

      expect((row['energy_kcal'] as num).toDouble(), closeTo(200, 0.01));
      expect(row['day_limit_kcal_snapshot'], 1800);
    });
  });

  group('DiaryService', () {
    late Database db;
    late IngredientRepository ingredientRepo;
    late MealRepository mealRepo;
    late DiaryEntryRepository entryRepo;
    late DailyLimitRepository limitRepo;
    late DiaryService service;
    late int ingredientId;
    late int mealId;

    setUp(() async {
      db = sqlite3.openInMemory();
      db.execute('PRAGMA foreign_keys = OFF;');
      _applyMigrations(db);
      ingredientRepo = IngredientRepository(db);
      mealRepo = MealRepository(db);
      entryRepo = DiaryEntryRepository(db);
      limitRepo = DailyLimitRepository(db);
      service = DiaryService(
        ingredientRepository: ingredientRepo,
        mealRepository: mealRepo,
        diaryEntryRepository: entryRepo,
        dailyLimitRepository: limitRepo,
      );

      // Seed a base ingredient and meal.
      ingredientId = await ingredientRepo.upsert(
        Ingredient(
          name: 'Apple',
          baseUnit: BaseUnitType.weight,
          per100: const Nutrients(
            energyKcal: 52,
            energyKj: 218,
            fat: 0.2,
            saturatedFat: 0.05,
            carbs: 14,
            sugars: 10,
            fiber: 2.4,
            protein: 0.3,
            salt: 0.0,
          ),
          units: const [
            IngredientUnit(
              label: '100g',
              unitType: IngredientUnitType.weight,
              grams: 100,
              isDefault: true,
            ),
            IngredientUnit(
              label: 'Piece',
              unitType: IngredientUnitType.count,
              grams: 180,
            ),
          ],
        ),
      );

      mealId = await mealRepo.upsert(
        Meal(
          name: 'Snack',
          items: [
            MealItem(
              ingredientId: ingredientId,
              ingredientUnitId: null,
              quantity: 180, // grams of apple
              grams: 180,
            ),
          ],
          units: const [
            MealUnit(label: 'portion', grams: 180, isDefault: true),
          ],
        ),
      );
    });

    tearDown(() {
      db.dispose();
    });

    test(
      'logs ingredient for the provided date with correct limit snapshot',
      () async {
        final targetDate = DateTime(2024, 10, 6);
        await limitRepo.upsert(DailyLimit(date: targetDate, kcal: 1900));

        final id = await service.logIngredient(
          date: targetDate,
          ingredientId: ingredientId,
          amount: 100,
        );

        final row = db.select('SELECT * FROM diary_entries WHERE id = ?', [
          id,
        ]).first;
        expect(row['entry_date'], '2024-10-06');
        expect(row['local_date'], '2024-10-06');
        expect(row['day_limit_kcal_snapshot'], 1900);
        expect((row['energy_kcal'] as num).toDouble(), closeTo(52, 0.01));
      },
    );

    test('logs meal using meal units and provided date', () async {
      final targetDate = DateTime(2024, 10, 7, 12);
      await limitRepo.upsert(DailyLimit(date: targetDate, kcal: 1800));

      final id = await service.logMeal(
        date: targetDate,
        mealId: mealId,
        amount: 1,
        unitLabel: 'portion',
      );

      final row = db.select('SELECT * FROM diary_entries WHERE id = ?', [
        id,
      ]).first;
      expect(row['entry_date'], '2024-10-07');
      expect(row['local_date'], '2024-10-07');
      expect(row['day_limit_kcal_snapshot'], 1800);
      // portion is 180g -> 52 kcal per 100g => ~93.6 kcal
      expect((row['energy_kcal'] as num).toDouble(), closeTo(93.6, 0.5));
      expect((row['grams'] as num).toDouble(), closeTo(180, 0.01));
    });

    test('logs mixed meal (grams + ml) with portion scaling', () async {
      final oatsId = await ingredientRepo.upsert(
        Ingredient(
          name: 'Oats',
          baseUnit: BaseUnitType.weight,
          per100: const Nutrients(
            energyKcal: 200,
            energyKj: 840,
            fat: 5,
            saturatedFat: 1,
            carbs: 34,
            sugars: 1,
            fiber: 5,
            protein: 7,
            salt: 0.02,
          ),
          units: const [
            IngredientUnit(
              label: '100g',
              unitType: IngredientUnitType.weight,
              grams: 100,
              isDefault: true,
            ),
          ],
        ),
      );

      final milkId = await ingredientRepo.upsert(
        Ingredient(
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
              label: '100ml',
              unitType: IngredientUnitType.volume,
              milliliters: 100,
              isDefault: true,
            ),
          ],
        ),
      );

      final porridgeMealId = await mealRepo.upsert(
        Meal(
          name: 'Porridge',
          items: [
            MealItem(
              ingredientId: oatsId,
              ingredientUnitId: null,
              quantity: 250,
              grams: 250,
            ),
            MealItem(
              ingredientId: milkId,
              ingredientUnitId: null,
              quantity: 150,
              milliliters: 150,
            ),
          ],
          units: const [
            MealUnit(label: 'portion', grams: 400, isDefault: true),
          ],
        ),
      );

      final targetDate = DateTime(2024, 10, 8);
      await limitRepo.upsert(DailyLimit(date: targetDate, kcal: 1700));

      final entryId = await service.logMeal(
        date: targetDate,
        mealId: porridgeMealId,
        amount: 0.5, // half portion -> 200g/ml total
        unitLabel: 'portion',
      );

      final row = db.select('SELECT * FROM diary_entries WHERE id = ?', [
        entryId,
      ]).first;

      // Per100 expected: (200kcal*2.5 + 60kcal*1.5) / 4 = 147.5 kcal
      // Half portion factor = 200g / 100 = 2 => ~295 kcal total
      expect((row['energy_kcal'] as num).toDouble(), closeTo(295, 0.5));
      expect((row['grams'] as num).toDouble(), closeTo(200, 0.01));
      expect(row['day_limit_kcal_snapshot'], 1700);
      expect(row['entry_date'], '2024-10-08');
    });
  });
}

void _applyMigrations(Database db) {
  for (final entry
      in AppMigrations.steps.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key))) {
    entry.value(db);
  }
}
