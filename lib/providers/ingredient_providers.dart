import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ingredient.dart';
import 'repositories.dart';

/// Visual filter options for the ingredient library.
enum IngredientFilter { all, favoritesOnly }

class _IngredientSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

/// Controls the current free text query typed by the user.
final ingredientSearchQueryProvider =
    NotifierProvider<_IngredientSearchQueryNotifier, String>(
      _IngredientSearchQueryNotifier.new,
    );

class _IngredientFilterNotifier extends Notifier<IngredientFilter> {
  @override
  IngredientFilter build() => IngredientFilter.all;

  void setFilter(IngredientFilter filter) => state = filter;
}

/// Controls whether we show all items or only favourites.
final ingredientFilterProvider =
    NotifierProvider<_IngredientFilterNotifier, IngredientFilter>(
      _IngredientFilterNotifier.new,
    );

/// Loads the ingredient list from the repository using the current filter/query.
final ingredientLibraryProvider = FutureProvider<List<Ingredient>>((ref) async {
  final repository = await ref.watch(ingredientRepositoryProvider.future);
  final query = ref.watch(ingredientSearchQueryProvider);
  final filter = ref.watch(ingredientFilterProvider);

  final items = await repository.search(
    query: query.trim().isEmpty ? null : query.trim(),
    favoritesFirst: true,
  );

  if (filter == IngredientFilter.favoritesOnly) {
    return items.where((ingredient) => ingredient.isFavorite).toList();
  }
  return items;
});

/// Provides helper methods for creating, updating or deleting ingredients.
final ingredientActionsProvider = Provider(IngredientActions.new);

class IngredientActions {
  IngredientActions(this._ref);

  final Ref _ref;

  Future<int> save(Ingredient ingredient) async {
    final repository = await _ref.read(ingredientRepositoryProvider.future);
    final id = await repository.upsert(ingredient);
    _ref.invalidate(ingredientLibraryProvider);
    return id;
  }

  Future<void> delete(int ingredientId) async {
    final repository = await _ref.read(ingredientRepositoryProvider.future);
    await repository.delete(ingredientId);
    _ref.invalidate(ingredientLibraryProvider);
  }
}
