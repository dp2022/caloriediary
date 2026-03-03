import '../../models/meal.dart';

class MealEntity {
  final int? id;
  final String name;
  final bool isFavorite;

  const MealEntity({this.id, required this.name, this.isFavorite = false});

  factory MealEntity.fromMap(Map<String, Object?> map) {
    return MealEntity(
      id: map['id'] as int?,
      name: map['name'] as String,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'is_favorite': isFavorite ? 1 : 0,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  Meal toModel({
    List<MealItem> items = const [],
    List<MealUnit> units = const [],
  }) {
    return Meal(
      id: id,
      name: name,
      items: items,
      units: units,
      isFavorite: isFavorite,
    );
  }
}
