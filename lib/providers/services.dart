import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/diary_service.dart';
import 'repositories.dart';

final diaryServiceProvider = FutureProvider<DiaryService>((ref) async {
  final ingredientRepo = await ref.watch(ingredientRepositoryProvider.future);
  final mealRepo = await ref.watch(mealRepositoryProvider.future);
  final entryRepo = await ref.watch(diaryEntryRepositoryProvider.future);
  final limitRepo = await ref.watch(dailyLimitRepositoryProvider.future);
  return DiaryService(
    ingredientRepository: ingredientRepo,
    mealRepository: mealRepo,
    diaryEntryRepository: entryRepo,
    dailyLimitRepository: limitRepo,
  );
});
