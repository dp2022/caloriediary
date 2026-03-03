import '../../models/ingredient.dart';

class IngredientUnitEntity {
  final int? id;
  final int ingredientId;
  final String label;
  final IngredientUnitType unitType;
  final double? grams;
  final double? milliliters;
  final bool isDefault;

  const IngredientUnitEntity({
    this.id,
    required this.ingredientId,
    required this.label,
    required this.unitType,
    this.grams,
    this.milliliters,
    this.isDefault = false,
  });

  factory IngredientUnitEntity.fromMap(Map<String, Object?> map) {
    return IngredientUnitEntity(
      id: map['id'] as int?,
      ingredientId: map['ingredient_id'] as int,
      label: map['label'] as String,
      unitType: _typeFrom(map['unit_type'] as String),
      grams: (map['grams'] as num?)?.toDouble(),
      milliliters: (map['milliliters'] as num?)?.toDouble(),
      isDefault: (map['is_default'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'ingredient_id': ingredientId,
      'label': label,
      'unit_type': _typeTo(unitType),
      'grams': grams,
      'milliliters': milliliters,
      'is_default': isDefault ? 1 : 0,
    };
  }

  IngredientUnit toModel() {
    return IngredientUnit(
      id: id,
      label: label,
      unitType: unitType,
      grams: grams,
      milliliters: milliliters,
      isDefault: isDefault,
    );
  }

  static IngredientUnitType _typeFrom(String value) {
    switch (value) {
      case 'volume':
        return IngredientUnitType.volume;
      case 'count':
        return IngredientUnitType.count;
      default:
        return IngredientUnitType.weight;
    }
  }

  static String _typeTo(IngredientUnitType type) {
    switch (type) {
      case IngredientUnitType.volume:
        return 'volume';
      case IngredientUnitType.count:
        return 'count';
      case IngredientUnitType.weight:
        return 'weight';
    }
  }
}
