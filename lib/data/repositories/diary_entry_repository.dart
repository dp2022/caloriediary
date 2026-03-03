import 'package:sqlite3/sqlite3.dart';

import '../../models/diary_entry.dart';
import '../../models/ingredient.dart';
import '../../models/meal.dart';
import '../../models/nutrients.dart';
import '../../utils/date_formats.dart';
import '../../utils/nutrient_calculator.dart';
import '../entities/diary_entry_entity.dart';

class DiaryEntryRepository {
  final Database db;

  DiaryEntryRepository(this.db);

  Future<int> logIngredient({
    required DateTime date,
    required Ingredient ingredient,
    IngredientUnit? unit,
    required double amount,
    int? dayLimitKcalSnapshot,
  }) async {
    final nutrients = NutrientCalculator.fromIngredientAmount(
      ingredient: ingredient,
      amount: amount,
      unit: unit,
    );
    final consumedGrams = _resolveConsumedGrams(
      ingredient.baseUnit,
      amount,
      unit?.grams,
    );
    final consumedMl = _resolveConsumedMilliliters(
      ingredient.baseUnit,
      amount,
      unit?.milliliters,
    );

    final localDay = startOfLocalDay(date);
    final loggedAtUtc = DateTime.now().toUtc();

    final entity = DiaryEntryEntity(
      entryDateTimeUtc: loggedAtUtc,
      localDate: localDay,
      type: DiaryEntryType.ingredient,
      itemId: ingredient.id!,
      unitLabel: unit?.label,
      amount: amount,
      grams: consumedGrams,
      milliliters: consumedMl,
      snapshot: nutrients,
      dayLimitKcalSnapshot: dayLimitKcalSnapshot,
      createdAt: DateTime.now(),
    );
    return _insert(entity);
  }

  Future<int> logMeal({
    required DateTime date,
    required Meal meal,
    MealUnit? unit,
    required double amount,
    required Nutrients snapshot,
    int? dayLimitKcalSnapshot,
  }) async {
    final localDay = startOfLocalDay(date);
    final loggedAtUtc = DateTime.now().toUtc();

    final entity = DiaryEntryEntity(
      entryDateTimeUtc: loggedAtUtc,
      localDate: localDay,
      type: DiaryEntryType.meal,
      itemId: meal.id!,
      unitLabel: unit?.label,
      amount: amount,
      grams: _resolveMealGrams(unit?.grams, amount),
      milliliters: _resolveMealMilliliters(unit?.milliliters, amount),
      snapshot: snapshot,
      dayLimitKcalSnapshot: dayLimitKcalSnapshot,
      createdAt: DateTime.now(),
    );
    return _insert(entity);
  }

  Future<void> updateAmount({
    required int id,
    required double amount,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Amount must be greater than zero');
    }
    final rows = db.select(
      'SELECT * FROM diary_entries WHERE id = ? LIMIT 1',
      [id],
    );
    if (rows.isEmpty) {
      throw ArgumentError('Entry $id not found');
    }
    final current = DiaryEntryEntity.fromMap(rows.first);
    if (current.amount == 0) {
      throw StateError('Cannot scale entry $id with zero amount');
    }
    final factor = amount / current.amount;
    final scaledSnapshot = current.snapshot.scaled(factor);
    final updatedGrams =
        current.grams != null ? current.grams! * factor : null;
    final updatedMl = current.milliliters != null ? current.milliliters! * factor : null;

    db.execute(
      '''
      UPDATE diary_entries
      SET amount = ?, energy_kcal = ?, energy_kj = ?, fat = ?, sat_fat = ?,
          carbs = ?, sugars = ?, fiber = ?, protein = ?, salt = ?,
          grams = ?, milliliters = ?
      WHERE id = ?
      ''',
      [
        amount,
        scaledSnapshot.energyKcal,
        scaledSnapshot.energyKj,
        scaledSnapshot.fat,
        scaledSnapshot.saturatedFat,
        scaledSnapshot.carbs,
        scaledSnapshot.sugars,
        scaledSnapshot.fiber,
        scaledSnapshot.protein,
        scaledSnapshot.salt,
        updatedGrams,
        updatedMl,
        id,
      ],
    );
  }

  Future<void> updateIngredientEntry({
    required int id,
    required Ingredient ingredient,
    IngredientUnit? unit,
    required double amount,
    int? dayLimitKcalSnapshot,
  }) async {
    final nutrients = NutrientCalculator.fromIngredientAmount(
      ingredient: ingredient,
      amount: amount,
      unit: unit,
    );
    final consumedGrams = _resolveConsumedGrams(
      ingredient.baseUnit,
      amount,
      unit?.grams,
    );
    final consumedMl = _resolveConsumedMilliliters(
      ingredient.baseUnit,
      amount,
      unit?.milliliters,
    );

    db.execute(
      '''
      UPDATE diary_entries
      SET entry_type = ?, item_id = ?, unit_label = ?, amount = ?, grams = ?, milliliters = ?,
          energy_kcal = ?, energy_kj = ?, fat = ?, sat_fat = ?, carbs = ?, sugars = ?, fiber = ?, protein = ?, salt = ?,
          day_limit_kcal_snapshot = ?
      WHERE id = ?
      ''',
      [
        'ingredient',
        ingredient.id!,
        unit?.label,
        amount,
        consumedGrams,
        consumedMl,
        nutrients.energyKcal,
        nutrients.energyKj,
        nutrients.fat,
        nutrients.saturatedFat,
        nutrients.carbs,
        nutrients.sugars,
        nutrients.fiber,
        nutrients.protein,
        nutrients.salt,
        dayLimitKcalSnapshot,
        id,
      ],
    );
  }

  Future<void> updateMealEntry({
    required int id,
    required Meal meal,
    MealUnit? unit,
    required double amount,
    required Nutrients snapshot,
    int? dayLimitKcalSnapshot,
  }) async {
    db.execute(
      '''
      UPDATE diary_entries
      SET entry_type = ?, item_id = ?, unit_label = ?, amount = ?, grams = ?, milliliters = ?,
          energy_kcal = ?, energy_kj = ?, fat = ?, sat_fat = ?, carbs = ?, sugars = ?, fiber = ?, protein = ?, salt = ?,
          day_limit_kcal_snapshot = ?
      WHERE id = ?
      ''',
      [
        'meal',
        meal.id!,
        unit?.label,
        amount,
        _resolveMealGrams(unit?.grams, amount),
        _resolveMealMilliliters(unit?.milliliters, amount),
        snapshot.energyKcal,
        snapshot.energyKj,
        snapshot.fat,
        snapshot.saturatedFat,
        snapshot.carbs,
        snapshot.sugars,
        snapshot.fiber,
        snapshot.protein,
        snapshot.salt,
        dayLimitKcalSnapshot,
        id,
      ],
    );
  }

  Future<void> delete(int id) async {
    db.execute('DELETE FROM diary_entries WHERE id = ?', [id]);
  }

  Future<List<DiaryEntry>> entriesForDate(DateTime date) async {
    final localDay = startOfLocalDay(date);
    final rows = db.select(
      '''
      SELECT * FROM diary_entries
      WHERE local_date = ?
      ORDER BY created_at ASC
      ''',
      [isoDate(localDay)],
    );
    return rows.map((e) => DiaryEntryEntity.fromMap(e).toModel()).toList();
  }

  int _insert(DiaryEntryEntity entity) {
    db.execute(
      '''
      INSERT INTO diary_entries
      (entry_date, entry_datetime_utc, local_date, entry_type, item_id, unit_label, amount, grams, milliliters,
       energy_kcal, energy_kj, fat, sat_fat, carbs, sugars, fiber, protein, salt,
       day_limit_kcal_snapshot, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        isoDate(entity.localDate),
        entity.entryDateTimeUtc.toIso8601String(),
        isoDate(entity.localDate),
        entity.type == DiaryEntryType.ingredient ? 'ingredient' : 'meal',
        entity.itemId,
        entity.unitLabel,
        entity.amount,
        entity.grams,
        entity.milliliters,
        entity.snapshot.energyKcal,
        entity.snapshot.energyKj,
        entity.snapshot.fat,
        entity.snapshot.saturatedFat,
        entity.snapshot.carbs,
        entity.snapshot.sugars,
        entity.snapshot.fiber,
        entity.snapshot.protein,
        entity.snapshot.salt,
        entity.dayLimitKcalSnapshot,
        entity.createdAt.toIso8601String(),
      ],
    );
    return db.lastInsertRowId;
  }

  double? _resolveConsumedGrams(
    BaseUnitType baseUnit,
    double amount,
    double? unitGrams,
  ) {
    if (baseUnit == BaseUnitType.weight) return amount;
    if (unitGrams != null && unitGrams > 0) {
      if (unitGrams == 100) return amount;
      return unitGrams * amount;
    }
    return null;
  }

  double? _resolveConsumedMilliliters(
    BaseUnitType baseUnit,
    double amount,
    double? unitMl,
  ) {
    if (baseUnit == BaseUnitType.volume) return amount;
    if (unitMl != null && unitMl > 0) {
      if (unitMl == 100) return amount;
      return unitMl * amount;
    }
    return null;
  }

  double? _resolveMealGrams(double? unitGrams, double amount) {
    if (unitGrams == null || unitGrams <= 0) return null;
    if (unitGrams == 100) return amount;
    return unitGrams * amount;
  }

  double? _resolveMealMilliliters(double? unitMl, double amount) {
    if (unitMl == null || unitMl <= 0) return null;
    if (unitMl == 100) return amount;
    return unitMl * amount;
  }
}
