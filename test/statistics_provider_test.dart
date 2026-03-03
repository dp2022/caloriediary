import 'package:caloriediary/data/db/app_database.dart';
import 'package:caloriediary/data/db/migrations.dart';
import 'package:caloriediary/data/entities/diary_entry_entity.dart';
import 'package:caloriediary/features/statistics/statistics_provider.dart';
import 'package:caloriediary/models/diary_entry.dart';
import 'package:caloriediary/models/nutrients.dart';
import 'package:caloriediary/utils/date_formats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
    'monthlyCalorieStatsProvider returns 30 days with today populated',
    () async {
      final db = sqlite3.openInMemory();
      db.execute('PRAGMA foreign_keys = OFF;');
      _applyMigrations(db);
      addTearDown(() => db.dispose());

      final today = DateTime.now();
      final todayLocal = DateTime(today.year, today.month, today.day);
      final yesterday = todayLocal.subtract(const Duration(days: 1));

      db.execute(
        'INSERT OR REPLACE INTO daily_limits (date, kcal) VALUES (?, ?), (?, ?);',
        [isoDate(todayLocal), 1500, isoDate(yesterday), 1600],
      );

      // Seed two days of entries.
      void insertEntry(DateTime localDay, double kcal, {int? dayLimit}) {
        final entity = DiaryEntryEntity(
          entryDateTimeUtc: DateTime.utc(
            localDay.year,
            localDay.month,
            localDay.day,
          ),
          localDate: localDay,
          type: DiaryEntryType.ingredient,
          itemId: 1,
          amount: 100,
          grams: 100,
          milliliters: null,
          unitLabel: '100g',
          snapshot: Nutrients(
            energyKcal: kcal,
            energyKj: kcal * 4.2,
            fat: 0,
            saturatedFat: 0,
            carbs: 0,
            sugars: 0,
            fiber: 0,
            protein: 0,
            salt: 0,
          ),
          dayLimitKcalSnapshot: dayLimit,
          createdAt: DateTime.now(),
        );
        db.execute(
          '''
        INSERT INTO diary_entries
        (entry_date, entry_datetime_utc, local_date, entry_type, item_id, unit_label, amount, grams, milliliters,
         energy_kcal, energy_kj, fat, sat_fat, carbs, sugars, fiber, protein, salt, day_limit_kcal_snapshot, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
          [
            isoDate(entity.localDate),
            entity.entryDateTimeUtc.toIso8601String(),
            isoDate(entity.localDate),
            'ingredient',
            entity.itemId,
            entity.unitLabel,
            entity.amount,
            entity.grams,
            entity.milliliters,
            entity.snapshot.energyKcal,
            entity.snapshot.energyKj,
            entity.snapshot.fat,
            entity.snapshot.saturatedFat,
            entity.snapshot.carbs,
            entity.snapshot.sugars,
            entity.snapshot.fiber,
            entity.snapshot.protein,
            entity.snapshot.salt,
            entity.dayLimitKcalSnapshot,
            entity.createdAt.toIso8601String(),
          ],
        );
      }

      insertEntry(todayLocal, 500, dayLimit: 1500);
      insertEntry(yesterday, 300, dayLimit: 1600);

      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(Future.value(db))],
      );
      addTearDown(container.dispose);

      final summaries = await container.read(
        monthlyCalorieStatsProvider.future,
      );
      expect(summaries.length, 30);

      final todaySummary = summaries.firstWhere(
        (s) => _sameDay(s.date, todayLocal),
        orElse: () => throw Exception('today summary missing'),
      );
      expect(todaySummary.energyKcal, closeTo(500, 0.01));
      expect(todaySummary.limitKcal, 1500);

      final yesterdaySummary = summaries.firstWhere(
        (s) => _sameDay(s.date, yesterday),
        orElse: () => throw Exception('yesterday summary missing'),
      );
      expect(yesterdaySummary.energyKcal, closeTo(300, 0.01));
      expect(yesterdaySummary.limitKcal, 1600);
    },
  );
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

void _applyMigrations(Database db) {
  for (final entry
      in AppMigrations.steps.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key))) {
    entry.value(db);
  }
}
