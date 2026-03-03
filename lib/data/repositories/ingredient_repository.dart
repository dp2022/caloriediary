import 'package:sqlite3/sqlite3.dart';

import '../../models/ingredient.dart';
import '../entities/ingredient_entity.dart';
import '../entities/ingredient_unit_entity.dart';

class IngredientRepository {
  final Database db;

  IngredientRepository(this.db);

  Future<int> upsert(Ingredient ingredient) async {
    return _transaction(() {
      final entity = IngredientEntity(
        id: ingredient.id,
        name: ingredient.name,
        ean: ingredient.ean,
        baseUnit: ingredient.baseUnit,
        per100: ingredient.per100,
        isFavorite: ingredient.isFavorite,
      );

      int id = ingredient.id ?? _insertIngredient(entity);
      if (ingredient.id != null) {
        _updateIngredient(entity);
      }

      // Replace units
      db.execute('DELETE FROM ingredient_units WHERE ingredient_id = ?', [id]);
      for (final unit in ingredient.units) {
        final unitEntity = IngredientUnitEntity(
          ingredientId: id,
          label: unit.label,
          unitType: unit.unitType,
          grams: unit.grams,
          milliliters: unit.milliliters,
          isDefault: unit.isDefault,
        );
        db.execute(
          '''
          INSERT INTO ingredient_units
          (ingredient_id, label, unit_type, grams, milliliters, is_default)
          VALUES (?, ?, ?, ?, ?, ?)
          ''',
          [
            unitEntity.ingredientId,
            unitEntity.label,
            _unitType(unitEntity.unitType),
            unitEntity.grams,
            unitEntity.milliliters,
            unitEntity.isDefault ? 1 : 0,
          ],
        );
      }
      return id;
    });
  }

  Future<({List<String> mealNames, int totalCount})>
      ingredientUsageInMeals(int ingredientId, {int limit = 3}) async {
    final namesRows = db.select(
      '''
      SELECT DISTINCT m.name
      FROM meal_items mi
      JOIN meals m ON m.id = mi.meal_id
      WHERE mi.ingredient_id = ?
      ORDER BY m.name COLLATE NOCASE ASC
      LIMIT ?
      ''',
      [ingredientId, limit],
    );

    final countRow = db.select(
      '''
      SELECT COUNT(DISTINCT meal_id) AS total
      FROM meal_items
      WHERE ingredient_id = ?
      ''',
      [ingredientId],
    );

    final names =
        namesRows.map((row) => row['name'] as String).toList(growable: false);
    final total = countRow.isNotEmpty ? (countRow.first['total'] as int) : 0;
    return (mealNames: names, totalCount: total);
  }

  Future<void> delete(int id) async {
    return _transaction(() {
      db.execute('DELETE FROM ingredient_units WHERE ingredient_id = ?', [id]);
      db.execute('DELETE FROM ingredients WHERE id = ?', [id]);
    });
  }

  Future<Ingredient?> findById(int id) async {
    final rows = db.select('SELECT * FROM ingredients WHERE id = ? LIMIT 1', [
      id,
    ]);
    if (rows.isEmpty) return null;
    final unitsRows = db.select(
      'SELECT * FROM ingredient_units WHERE ingredient_id = ? ORDER BY id',
      [id],
    );
    final entity = IngredientEntity.fromMap(rows.first);
    final units = unitsRows
        .map((u) => IngredientUnitEntity.fromMap(u).toModel())
        .toList();
    return entity.toModel(units: units);
  }

  Future<List<Ingredient>> search({
    String? query,
    bool favoritesFirst = true,
  }) async {
    final params = <Object?>[];
    final buffer = StringBuffer('SELECT * FROM ingredients');
    if (query != null && query.trim().isNotEmpty) {
      buffer.write(' WHERE name LIKE ? OR ean = ?');
      params.add('%${query.trim()}%');
      params.add(query.trim());
    }
    buffer.write(' ORDER BY ');
    if (favoritesFirst) buffer.write('is_favorite DESC, ');
    buffer.write('name COLLATE NOCASE ASC');

    final rows = db.select(buffer.toString(), params);
    final result = <Ingredient>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final units = db.select(
        'SELECT * FROM ingredient_units WHERE ingredient_id = ? ORDER BY id',
        [id],
      );
      result.add(
        IngredientEntity.fromMap(row).toModel(
          units: units
              .map((u) => IngredientUnitEntity.fromMap(u).toModel())
              .toList(),
        ),
      );
    }
    return result;
  }

  int _insertIngredient(IngredientEntity entity) {
    db.execute(
      '''
      INSERT INTO ingredients
      (name, ean, base_unit, energy_kcal_per_100, energy_kj_per_100, fat_per_100,
       sat_fat_per_100, carbs_per_100, sugars_per_100, fiber_per_100, protein_per_100,
       salt_per_100, is_favorite, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'), datetime('now'))
      ''',
      [
        entity.name,
        entity.ean,
        entity.baseUnit == BaseUnitType.weight ? 'weight' : 'volume',
        entity.per100.energyKcal,
        entity.per100.energyKj,
        entity.per100.fat,
        entity.per100.saturatedFat,
        entity.per100.carbs,
        entity.per100.sugars,
        entity.per100.fiber,
        entity.per100.protein,
        entity.per100.salt,
        entity.isFavorite ? 1 : 0,
      ],
    );
    return db.lastInsertRowId;
  }

  void _updateIngredient(IngredientEntity entity) {
    db.execute(
      '''
      UPDATE ingredients SET
        name = ?, ean = ?, base_unit = ?, energy_kcal_per_100 = ?, energy_kj_per_100 = ?,
        fat_per_100 = ?, sat_fat_per_100 = ?, carbs_per_100 = ?, sugars_per_100 = ?,
        fiber_per_100 = ?, protein_per_100 = ?, salt_per_100 = ?, is_favorite = ?,
        updated_at = ?
      WHERE id = ?
      ''',
      [
        entity.name,
        entity.ean,
        entity.baseUnit == BaseUnitType.weight ? 'weight' : 'volume',
        entity.per100.energyKcal,
        entity.per100.energyKj,
        entity.per100.fat,
        entity.per100.saturatedFat,
        entity.per100.carbs,
        entity.per100.sugars,
        entity.per100.fiber,
        entity.per100.protein,
        entity.per100.salt,
        entity.isFavorite ? 1 : 0,
        DateTime.now().toIso8601String(),
        entity.id,
      ],
    );
  }

  String _unitType(IngredientUnitType type) {
    switch (type) {
      case IngredientUnitType.volume:
        return 'volume';
      case IngredientUnitType.count:
        return 'count';
      case IngredientUnitType.weight:
        return 'weight';
    }
  }

  Future<T> _transaction<T>(T Function() action) async {
    db.execute('BEGIN');
    try {
      final result = action();
      db.execute('COMMIT');
      return result;
    } catch (e) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }
}
