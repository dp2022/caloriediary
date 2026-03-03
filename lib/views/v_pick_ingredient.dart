import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ingredient.dart';
import '../providers/repositories.dart';

class PickIngredientPage extends ConsumerStatefulWidget {
  const PickIngredientPage({super.key});

  @override
  ConsumerState<PickIngredientPage> createState() => _PickIngredientPageState();
}

class _PickIngredientPageState extends ConsumerState<PickIngredientPage> {
  String _query = '';
  Ingredient? _selected;

  @override
  Widget build(BuildContext context) {
    final ingredientsFuture = ref.watch(ingredientRepositoryProvider.future);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Ingredient'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton.filled(
              onPressed: _selected == null
                  ? null
                  : () => Navigator.of(context).pop(_selected),
              icon: const Icon(Icons.check),
              tooltip: 'Confirm selection',
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  _query = value;
                });
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Ingredient>>(
              future: ingredientsFuture.then(
                (repo) => repo.search(query: _query.isEmpty ? null : _query),
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Failed to load: ${snapshot.error}'),
                  );
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Center(child: Text('No ingredients'));
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final ing = items[index];
                    final selected = _selected?.id == ing.id;
                    return ListTile(
                      title: Text(ing.name),
                      subtitle: Text(
                        '${ing.per100.energyKcal.toStringAsFixed(0)} kcal/100${ing.baseUnit == BaseUnitType.weight ? 'g' : 'ml'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (ing.isFavorite)
                            const Icon(Icons.star, color: Colors.amber),
                          if (selected)
                            const Padding(
                              padding: EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              ),
                            ),
                        ],
                      ),
                      selected: selected,
                      onTap: () {
                        setState(() {
                          _selected = ing;
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
