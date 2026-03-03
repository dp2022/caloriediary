import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/meal.dart';
import '../../providers/repositories.dart';

final mealsSearchProvider = FutureProvider.family<List<Meal>, String?>((
  ref,
  query,
) async {
  final repo = await ref.watch(mealRepositoryProvider.future);
  return repo.search(query: query);
});
