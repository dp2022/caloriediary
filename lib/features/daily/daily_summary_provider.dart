import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import 'daily_summary.dart';
import 'daily_summary_repository.dart';

final dailySummaryRepositoryProvider = FutureProvider<DailySummaryRepository>((
  ref,
) async {
  final db = await ref.watch(databaseProvider);
  return DailySummaryRepository(db);
});

final dailySummaryProvider = FutureProvider.family<DailySummary, DateTime>((
  ref,
  date,
) async {
  final repo = await ref.watch(dailySummaryRepositoryProvider.future);
  return repo.summaryFor(date);
});
