import 'nutrients.dart';

class MealUnit {
  final int? id;
  final String label;
  final double? grams;
  final double? milliliters;
  final bool isDefault;

  const MealUnit({
    this.id,
    required this.label,
    this.grams,
    this.milliliters,
    this.isDefault = false,
  });
}

class MealItem {
  final int? id;
  final int ingredientId;
  final int? ingredientUnitId;
  final double quantity; // amount in chosen unit
  final double? grams;
  final double? milliliters;

  const MealItem({
    this.id,
    required this.ingredientId,
    this.ingredientUnitId,
    required this.quantity,
    this.grams,
    this.milliliters,
  });
}

class Meal {
  final int? id;
  final String name;
  final List<MealItem> items;
  final List<MealUnit> units;
  final bool isFavorite;
  final Nutrients? per100Snapshot; // computed and cached for convenience

  const Meal({
    this.id,
    required this.name,
    this.items = const [],
    this.units = const [],
    this.isFavorite = false,
    this.per100Snapshot,
  });
}
