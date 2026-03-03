import 'nutrients.dart';

enum DiaryEntryType { ingredient, meal }

class DiaryEntry {
  final int? id;
  final DateTime entryDateTimeUtc;
  final DateTime localDate;
  final DiaryEntryType type;
  final int itemId; // references ingredient or meal by type
  final String? unitLabel;
  final double amount;
  final double? grams;
  final double? milliliters;
  final Nutrients snapshot;
  final int? dayLimitKcalSnapshot;
  final DateTime createdAt;

  const DiaryEntry({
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
}
