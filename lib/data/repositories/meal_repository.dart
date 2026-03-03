import 'package:sqlite3/sqlite3.dart';

import '../../models/meal.dart';
import '../entities/meal_entity.dart';
import '../entities/meal_item_entity.dart';
import '../entities/meal_unit_entity.dart';

class MealRepository {
  final Database db;

  MealRepository(this.db);

  Future<int> upsert(Meal meal) async {
    return _transaction(() {
      final entity = MealEntity(
        id: meal.id,
        name: meal.name,
        isFavorite: meal.isFavorite,
      );
      int id = meal.id ?? _insertMeal(entity);
      if (meal.id != null) {
        _updateMeal(entity);
      }

      db.execute('DELETE FROM meal_items WHERE meal_id = ?', [id]);
      db.execute('DELETE FROM meal_units WHERE meal_id = ?', [id]);

      for (int i = 0; i < meal.items.length; i++) {
        final item = meal.items[i];
        final itemEntity = MealItemEntity(
          mealId: id,
          ingredientId: item.ingredientId,
          ingredientUnitId: item.ingredientUnitId,
          quantity: item.quantity,
          grams: item.grams,
          milliliters: item.milliliters,
          position: i,
        );
        db.execute(
          '''
          INSERT INTO meal_items
          (meal_id, ingredient_id, ingredient_unit_id, quantity, grams, milliliters, position)
          VALUES (?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            itemEntity.mealId,
            itemEntity.ingredientId,
            itemEntity.ingredientUnitId,
            itemEntity.quantity,
            itemEntity.grams,
            itemEntity.milliliters,
            itemEntity.position,
          ],
        );
      }

      for (final unit in meal.units) {
        final unitEntity = MealUnitEntity(
          mealId: id,
          label: unit.label,
          grams: unit.grams,
          milliliters: unit.milliliters,
          isDefault: unit.isDefault,
        );
        db.execute(
          '''
          INSERT INTO meal_units (meal_id, label, grams, milliliters, is_default)
          VALUES (?, ?, ?, ?, ?)
          ''',
          [
            unitEntity.mealId,
            unitEntity.label,
            unitEntity.grams,
            unitEntity.milliliters,
            unitEntity.isDefault ? 1 : 0,
          ],
        );
      }

      return id;
    });
  }

  Future<void> delete(int id) async {
    return _transaction(() {
      db.execute('DELETE FROM meal_items WHERE meal_id = ?', [id]);
      db.execute('DELETE FROM meal_units WHERE meal_id = ?', [id]);
      db.execute('DELETE FROM meals WHERE id = ?', [id]);
    });
  }

  Future<Meal?> findById(int id) async {
    final rows = db.select('SELECT * FROM meals WHERE id = ? LIMIT 1', [id]);
    if (rows.isEmpty) return null;
    final itemsRows = db.select(
      'SELECT * FROM meal_items WHERE meal_id = ? ORDER BY position',
      [id],
    );
    final unitsRows = db.select('SELECT * FROM meal_units WHERE meal_id = ?', [
      id,
    ]);
    final entity = MealEntity.fromMap(rows.first);
    return entity.toModel(
      items: itemsRows.map((m) => MealItemEntity.fromMap(m).toModel()).toList(),
      units: unitsRows.map((u) => MealUnitEntity.fromMap(u).toModel()).toList(),
    );
  }

  Future<List<Meal>> search({String? query, bool favoritesFirst = true}) async {
    final params = <Object?>[];
    final buffer = StringBuffer('SELECT * FROM meals');
    if (query != null && query.trim().isNotEmpty) {
      buffer.write(' WHERE name LIKE ?');
      params.add('%${query.trim()}%');
    }
    buffer.write(' ORDER BY ');
    if (favoritesFirst) buffer.write('is_favorite DESC, ');
    buffer.write('name COLLATE NOCASE ASC');

    final rows = db.select(buffer.toString(), params);
    final result = <Meal>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final itemsRows = db.select(
        'SELECT * FROM meal_items WHERE meal_id = ? ORDER BY position',
        [id],
      );
      final unitsRows = db.select(
        'SELECT * FROM meal_units WHERE meal_id = ?',
        [id],
      );
      result.add(
        MealEntity.fromMap(row).toModel(
          items: itemsRows
              .map((m) => MealItemEntity.fromMap(m).toModel())
              .toList(),
          units: unitsRows
              .map((u) => MealUnitEntity.fromMap(u).toModel())
              .toList(),
        ),
      );
    }
    return result;
  }

  int _insertMeal(MealEntity entity) {
    db.execute(
      '''
      INSERT INTO meals (name, is_favorite, created_at, updated_at)
      VALUES (?, ?, datetime('now'), datetime('now'))
      ''',
      [entity.name, entity.isFavorite ? 1 : 0],
    );
    return db.lastInsertRowId;
  }

  void _updateMeal(MealEntity entity) {
    db.execute(
      '''
      UPDATE meals
      SET name = ?, is_favorite = ?, updated_at = ?
      WHERE id = ?
      ''',
      [
        entity.name,
        entity.isFavorite ? 1 : 0,
        DateTime.now().toIso8601String(),
        entity.id,
      ],
    );
  }

  Future<T> _transaction<T>(T Function() action) async {
    db.execute('BEGIN');
    try {
      final result = action();
      db.execute('COMMIT');
      return result;
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }
}
