import 'package:caloriediary/app.dart';
import 'package:caloriediary/data/db/app_database.dart';
import 'package:caloriediary/data/db/migrations.dart';
import 'package:caloriediary/data/entities/diary_entry_entity.dart';
import 'package:caloriediary/models/diary_entry.dart';
import 'package:caloriediary/models/nutrients.dart';
import 'package:caloriediary/utils/date_formats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  testWidgets('Diary shows entries for selected day and refreshes on add', (
    tester,
  ) async {
    final db = sqlite3.openInMemory();
    db.execute('PRAGMA foreign_keys = OFF;');
    _applyMigrations(db);

    // Seed an entry for yesterday and nothing for today.
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final entity = DiaryEntryEntity(
      entryDateTimeUtc: DateTime.now().toUtc(),
      localDate: startOfLocalDay(yesterday),
      type: DiaryEntryType.ingredient,
      itemId: 1,
      amount: 100,
      grams: 100,
      milliliters: null,
      unitLabel: '100g',
      snapshot: const Nutrients(
        energyKcal: 200,
        energyKj: 840,
        fat: 10,
        saturatedFat: 2,
        carbs: 20,
        sugars: 5,
        fiber: 3,
        protein: 7,
        salt: 0.5,
      ),
      dayLimitKcalSnapshot: 2000,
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

    addTearDown(() => db.dispose());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Override databaseProvider to use in-memory DB with seed.
          databaseProvider.overrideWithValue(Future.value(db)),
        ],
        child: const CalorieDiaryApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Switch to Diary tab (Statistics is default).
    await tester.tap(find.text('Diary'));
    await tester.pumpAndSettle();

    // Diary tab should show the seeded kcal value for yesterday after tapping Prev.
    expect(find.textContaining('Calories'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('200'),
      findsWidgets,
    ); // kcal displayed somewhere

    // Navigate back to today and ensure no entries text shows.
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.textContaining('No entries yet'), findsOneWidget);
  });
}

void _applyMigrations(Database db) {
  for (final entry
      in AppMigrations.steps.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key))) {
    entry.value(db);
  }
}
