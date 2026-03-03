import '../../models/diary_entry.dart';
import '../../models/nutrients.dart';
import '../../utils/date_formats.dart';

class DiaryEntryEntity {
  final int? id;
  final DateTime entryDateTimeUtc;
  final DateTime localDate;
  final DiaryEntryType type;
  final int itemId;
  final String? unitLabel;
  final double amount;
  final double? grams;
  final double? milliliters;
  final Nutrients snapshot;
  final int? dayLimitKcalSnapshot;
  final DateTime createdAt;

  const DiaryEntryEntity({
    this.id,
    required this.entryDateTimeUtc,
    required this.localDate,
    required this.type,
    required this.itemId,
    this.unitLabel,
    required this.amount,
    this.grams,
    this.milliliters,
    required this.snapshot,
    this.dayLimitKcalSnapshot,
    required this.createdAt,
  });

  factory DiaryEntryEntity.fromMap(Map<String, Object?> map) {
    final entryDateString = map['entry_date'] as String?;
    final entryDateTimeUtcString = map['entry_datetime_utc'] as String?;
    final localDateString = map['local_date'] as String?;

    final parsedLocalDate = localDateString != null
        ? DateTime.parse('${localDateString}T00:00:00')
        : entryDateString != null
            ? DateTime.parse('${entryDateString}T00:00:00')
            : DateTime.now();
    final parsedEntryDateTimeUtc = entryDateTimeUtcString != null
        ? DateTime.parse(entryDateTimeUtcString).toUtc()
        : entryDateString != null
            ? DateTime.parse('${entryDateString}T00:00:00Z')
            : DateTime.now().toUtc();

    return DiaryEntryEntity(
      id: map['id'] as int?,
      entryDateTimeUtc: parsedEntryDateTimeUtc,
      localDate: parsedLocalDate,
      type: (map['entry_type'] as String) == 'ingredient'
          ? DiaryEntryType.ingredient
          : DiaryEntryType.meal,
      itemId: map['item_id'] as int,
      unitLabel: map['unit_label'] as String?,
      amount: (map['amount'] as num).toDouble(),
      grams: (map['grams'] as num?)?.toDouble(),
      milliliters: (map['milliliters'] as num?)?.toDouble(),
      snapshot: Nutrients(
        energyKcal: (map['energy_kcal'] as num).toDouble(),
        energyKj: (map['energy_kj'] as num).toDouble(),
        fat: (map['fat'] as num).toDouble(),
        saturatedFat: (map['sat_fat'] as num).toDouble(),
        carbs: (map['carbs'] as num).toDouble(),
        sugars: (map['sugars'] as num).toDouble(),
        fiber: (map['fiber'] as num).toDouble(),
        protein: (map['protein'] as num).toDouble(),
        salt: (map['salt'] as num).toDouble(),
      ),
      dayLimitKcalSnapshot: map['day_limit_kcal_snapshot'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'entry_date': _dateString(localDate),
      'entry_datetime_utc': entryDateTimeUtc.toUtc().toIso8601String(),
      'local_date': _dateString(localDate),
      'entry_type': type == DiaryEntryType.ingredient ? 'ingredient' : 'meal',
      'item_id': itemId,
      'unit_label': unitLabel,
      'amount': amount,
      'grams': grams,
      'milliliters': milliliters,
      'energy_kcal': snapshot.energyKcal,
      'energy_kj': snapshot.energyKj,
      'fat': snapshot.fat,
      'sat_fat': snapshot.saturatedFat,
      'carbs': snapshot.carbs,
      'sugars': snapshot.sugars,
      'fiber': snapshot.fiber,
      'protein': snapshot.protein,
      'salt': snapshot.salt,
      'day_limit_kcal_snapshot': dayLimitKcalSnapshot,
      'created_at': createdAt.toIso8601String(),
    };
  }

  DiaryEntry toModel() {
    return DiaryEntry(
      id: id,
      entryDateTimeUtc: entryDateTimeUtc,
      localDate: localDate,
      type: type,
      itemId: itemId,
      unitLabel: unitLabel,
      amount: amount,
      grams: grams,
      milliliters: milliliters,
      snapshot: snapshot,
      dayLimitKcalSnapshot: dayLimitKcalSnapshot,
      createdAt: createdAt,
    );
  }
}

String _dateString(DateTime date) => isoDate(date);
