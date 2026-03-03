import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/ingredient.dart';
import '../../providers/repositories.dart';

final ingredientsSearchProvider =
    FutureProvider.family<List<Ingredient>, String?>((ref, query) async {
      final repo = await ref.watch(ingredientRepositoryProvider.future);
      return repo.search(query: query);
    });
