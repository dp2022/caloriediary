import 'nutrients.dart';

enum BaseUnitType { weight, volume }

enum IngredientUnitType { weight, volume, count }

class IngredientUnit {
  final int? id;
  final String label;
  final IngredientUnitType unitType;
  final double? grams;
  final double? milliliters;
  final bool isDefault;

  const IngredientUnit({
    this.id,
    required this.label,
    required this.unitType,
    this.grams,
    this.milliliters,
    this.isDefault = false,
  });
}

class Ingredient {
  final int? id;
  final String name;
  final String? ean;
  final BaseUnitType baseUnit;
  final Nutrients per100;
  final List<IngredientUnit> units;
  final bool isFavorite;

  const Ingredient({
    this.id,
    required this.name,
    required this.baseUnit,
    required this.per100,
    this.ean,
    this.units = const [],
    this.isFavorite = false,
  });
}
