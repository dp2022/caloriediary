import '../../models/meal.dart';

class MealItemEntity {
  final int? id;
  final int mealId;
  final int ingredientId;
  final int? ingredientUnitId;
  final double quantity;
  final double? grams;
  final double? milliliters;
  final int position;

  const MealItemEntity({
    this.id,
    required this.mealId,
    required this.ingredientId,
    this.ingredientUnitId,
    required this.quantity,
    this.grams,
    this.milliliters,
    this.position = 0,
  });

  factory MealItemEntity.fromMap(Map<String, Object?> map) {
    return MealItemEntity(
      id: map['id'] as int?,
      mealId: map['meal_id'] as int,
      ingredientId: map['ingredient_id'] as int,
      ingredientUnitId: map['ingredient_unit_id'] as int?,
      quantity: (map['quantity'] as num).toDouble(),
      grams: (map['grams'] as num?)?.toDouble(),
      milliliters: (map['milliliters'] as num?)?.toDouble(),
      position: (map['position'] as int?) ?? 0,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'meal_id': mealId,
      'ingredient_id': ingredientId,
      'ingredient_unit_id': ingredientUnitId,
      'quantity': quantity,
      'grams': grams,
      'milliliters': milliliters,
      'position': position,
    };
  }

  MealItem toModel() {
    return MealItem(
      id: id,
      ingredientId: ingredientId,
      ingredientUnitId: ingredientUnitId,
      quantity: quantity,
      grams: grams,
      milliliters: milliliters,
    );
  }
}
