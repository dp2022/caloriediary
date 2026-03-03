import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../daily/daily_summary.dart';
import '../daily/daily_summary_provider.dart';

/// Provides daily summaries for the last 30 days (including today).
final monthlyCalorieStatsProvider =
    FutureProvider.autoDispose<List<DailySummary>>((ref) async {
  final repository = await ref.watch(dailySummaryRepositoryProvider.future);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(const Duration(days: 29));

  final summaries = <DailySummary>[];
  for (var i = 0; i < 30; i++) {
    final date = start.add(Duration(days: i));
    summaries.add(await repository.summaryFor(date));
  }
  return summaries;
});
