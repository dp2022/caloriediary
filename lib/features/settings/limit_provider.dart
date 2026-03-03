import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/daily_limit.dart';
import '../../providers/repositories.dart';
import '../statistics/statistics_provider.dart';
import '../daily/daily_summary_provider.dart';

final dailyLimitForDateProvider = FutureProvider.family<DailyLimit?, DateTime>((
  ref,
  date,
) async {
  final repo = await ref.watch(dailyLimitRepositoryProvider.future);
  return repo.findByDate(date);
});

final updateDailyLimitProvider = Provider.autoDispose
    .family<Future<void>, ({DateTime date, int kcal})>((ref, input) async {
      final repo = await ref.watch(dailyLimitRepositoryProvider.future);
      await repo.upsert(DailyLimit(date: input.date, kcal: input.kcal));
      ref.invalidate(dailyLimitForDateProvider(input.date));
      ref.invalidate(dailySummaryProvider);
      ref.invalidate(monthlyCalorieStatsProvider);
    });
