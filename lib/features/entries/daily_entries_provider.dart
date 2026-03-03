import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/repositories.dart';
import '../../models/diary_entry.dart';

final dailyEntriesProvider = FutureProvider.family<List<DiaryEntry>, DateTime>((
  ref,
  date,
) async {
  final repo = await ref.watch(diaryEntryRepositoryProvider.future);
  return repo.entriesForDate(date);
});
