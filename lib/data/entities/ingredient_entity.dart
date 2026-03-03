import '../../models/ingredient.dart';
import '../../models/nutrients.dart';

class IngredientEntity {
  final int? id;
  final String name;
  final String? ean;
  final BaseUnitType baseUnit;
  final Nutrients per100;
  final bool isFavorite;

  const IngredientEntity({
    this.id,
    required this.name,
    this.ean,
    required this.baseUnit,
    required this.per100,
    this.isFavorite = false,
  });

  factory IngredientEntity.fromMap(Map<String, Object?> map) {
    return IngredientEntity(
      id: map['id'] as int?,
      name: map['name'] as String,
      ean: map['ean'] as String?,
      baseUnit: (map['base_unit'] as String) == 'weight'
          ? BaseUnitType.weight
          : BaseUnitType.volume,
      per100: Nutrients(
        energyKcal: (map['energy_kcal_per_100'] as num).toDouble(),
        energyKj: (map['energy_kj_per_100'] as num).toDouble(),
        fat: (map['fat_per_100'] as num).toDouble(),
        saturatedFat: (map['sat_fat_per_100'] as num).toDouble(),
        carbs: (map['carbs_per_100'] as num).toDouble(),
        sugars: (map['sugars_per_100'] as num).toDouble(),
        fiber: (map['fiber_per_100'] as num).toDouble(),
        protein: (map['protein_per_100'] as num).toDouble(),
        salt: (map['salt_per_100'] as num).toDouble(),
      ),
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'ean': ean,
      'base_unit': baseUnit == BaseUnitType.weight ? 'weight' : 'volume',
      'energy_kcal_per_100': per100.energyKcal,
      'energy_kj_per_100': per100.energyKj,
      'fat_per_100': per100.fat,
      'sat_fat_per_100': per100.saturatedFat,
      'carbs_per_100': per100.carbs,
      'sugars_per_100': per100.sugars,
      'fiber_per_100': per100.fiber,
      'protein_per_100': per100.protein,
      'salt_per_100': per100.salt,
      'is_favorite': isFavorite ? 1 : 0,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  Ingredient toModel({List<IngredientUnit> units = const []}) {
    return Ingredient(
      id: id,
      name: name,
      ean: ean,
      baseUnit: baseUnit,
      per100: per100,
      units: units,
      isFavorite: isFavorite,
    );
  }
}
