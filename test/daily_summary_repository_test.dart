import 'package:caloriediary/data/db/migrations.dart';
import 'package:caloriediary/features/daily/daily_summary_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('DailySummaryRepository', () {
    late Database db;
    late DailySummaryRepository repo;

    setUp(() {
      db = sqlite3.openInMemory();
      _applyMigrations(db);
      repo = DailySummaryRepository(db);
    });

    tearDown(() {
      db.dispose();
    });

    test('aggregates kcal and macros for a given date', () async {
      db.execute('''
        INSERT INTO diary_entries (
          entry_date, entry_datetime_utc, local_date, entry_type, item_id, unit_label, amount, grams, milliliters,
          energy_kcal, energy_kj, fat, sat_fat, carbs, sugars, fiber, protein, salt,
          day_limit_kcal_snapshot, created_at
        ) VALUES
        ('2024-10-01', '2024-10-01T08:00:00Z', '2024-10-01', 'ingredient', 1, '100g', 100, 100, null, 200, 840, 10, 2, 20, 5, 3, 7, 0.5, 2000, '2024-10-01T08:05:00Z'),
        ('2024-10-01', '2024-10-01T09:00:00Z', '2024-10-01', 'meal', 2, 'portion', 1, 200, null, 500, 2100, 20, 5, 60, 12, 6, 25, 1.0, 2000, '2024-10-01T09:05:00Z');
      ''');
      db.execute(
        "INSERT INTO daily_limits (date, kcal) VALUES ('2024-10-01', 2200);",
      );

      final summary = await repo.summaryFor(DateTime.utc(2024, 10, 1));
      expect(summary.energyKcal, closeTo(700, 0.01));
      expect(summary.carbs, closeTo(80, 0.01));
      expect(summary.sugars, closeTo(17, 0.01));
      expect(summary.protein, closeTo(32, 0.01));
      expect(summary.fat, closeTo(30, 0.01));
      expect(summary.salt, closeTo(1.5, 0.01));
      expect(summary.limitKcal, 2200);
    });
  });
}

void _applyMigrations(Database db) {
  for (final entry
      in AppMigrations.steps.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key))) {
    entry.value(db);
  }
}
