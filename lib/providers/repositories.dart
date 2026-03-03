import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqlite3/sqlite3.dart';

import '../data/db/app_database.dart';
import '../data/repositories/daily_limit_repository.dart';
import '../data/repositories/diary_entry_repository.dart';
import '../data/repositories/ingredient_repository.dart';
import '../data/repositories/meal_repository.dart';

final _databaseProvider = Provider<Future<Database>>(
  (ref) => ref.watch(databaseProvider),
);

final ingredientRepositoryProvider = FutureProvider<IngredientRepository>((
  ref,
) async {
  final db = await ref.watch(_databaseProvider);
  return IngredientRepository(db);
});

final mealRepositoryProvider = FutureProvider<MealRepository>((ref) async {
  final db = await ref.watch(_databaseProvider);
  return MealRepository(db);
});

final diaryEntryRepositoryProvider = FutureProvider<DiaryEntryRepository>((
  ref,
) async {
  final db = await ref.watch(_databaseProvider);
  return DiaryEntryRepository(db);
});

final dailyLimitRepositoryProvider = FutureProvider<DailyLimitRepository>((
  ref,
) async {
  final db = await ref.watch(_databaseProvider);
  return DailyLimitRepository(db);
});
