import '../../models/meal.dart';

class MealUnitEntity {
  final int? id;
  final int mealId;
  final String label;
  final double? grams;
  final double? milliliters;
  final bool isDefault;

  const MealUnitEntity({
    this.id,
    required this.mealId,
    required this.label,
    this.grams,
    this.milliliters,
    this.isDefault = false,
  });

  factory MealUnitEntity.fromMap(Map<String, Object?> map) {
    return MealUnitEntity(
      id: map['id'] as int?,
      mealId: map['meal_id'] as int,
      label: map['label'] as String,
      grams: (map['grams'] as num?)?.toDouble(),
      milliliters: (map['milliliters'] as num?)?.toDouble(),
      isDefault: (map['is_default'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'meal_id': mealId,
      'label': label,
      'grams': grams,
      'milliliters': milliliters,
      'is_default': isDefault ? 1 : 0,
    };
  }

  MealUnit toModel() {
    return MealUnit(
      id: id,
      label: label,
      grams: grams,
      milliliters: milliliters,
      isDefault: isDefault,
    );
  }
}
