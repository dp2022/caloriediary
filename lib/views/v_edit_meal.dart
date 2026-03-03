import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ingredient.dart';
import '../models/meal.dart';
import '../providers/repositories.dart';
import 'v_pick_ingredient.dart';

class EditMealPage extends ConsumerStatefulWidget {
  const EditMealPage({super.key, this.meal});

  final Meal? meal;

  @override
  ConsumerState<EditMealPage> createState() => _EditMealPageState();
}

class _EditMealPageState extends ConsumerState<EditMealPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  bool _favorite = false;
  bool _saving = false;
  final List<_MealItemRow> _items = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.meal?.name ?? '');
    _favorite = widget.meal?.isFavorite ?? false;
    if (widget.meal != null) {
      for (final item in widget.meal!.items) {
        _items.add(
          _MealItemRow(
            ingredientId: item.ingredientId,
            quantity: item.grams ?? item.quantity,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ingredientsFuture = ref.watch(ingredientRepositoryProvider.future);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.meal == null ? 'Add Meal' : 'Edit Meal'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FutureBuilder<List<Ingredient>>(
              future: ingredientsFuture.then(
                (repo) => repo.search(query: null),
              ),
              builder: (context, snapshot) {
                final ingredients = snapshot.data ?? <Ingredient>[];
                final ready =
                    snapshot.connectionState == ConnectionState.done &&
                    snapshot.error == null;
                return IconButton.filled(
                  onPressed: _saving || !_canSaveWith(ingredients) || !ready
                      ? null
                      : () => _onSave(ingredients),
                  icon: const Icon(Icons.check),
                  tooltip: widget.meal == null ? 'Create' : 'Save changes',
                );
              },
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Ingredient>>(
        future: ingredientsFuture.then((repo) => repo.search(query: null)),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Failed to load ingredients: ${snapshot.error}'),
            );
          }
          final ingredients = snapshot.data ?? [];
          return _buildForm(context, ingredients);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addItemRow,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildForm(BuildContext context, List<Ingredient> ingredients) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: () => setState(() => _favorite = !_favorite),
                  icon: Icon(
                    _favorite ? Icons.star : Icons.star_border,
                    color: _favorite ? Colors.amber : null,
                  ),
                  tooltip: 'Favorite',
                ),
              ],
            ),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Meal name *'),
              validator: (v) =>
                  v == null || v.isEmpty ? 'Meal name is required' : null,
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final row = _items[index];
                return _MealItemEditor(
                  key: ValueKey(row),
                  row: row,
                  ingredients: ingredients,
                  onPickIngredient: () => _pickIngredient(context),
                  onRemove: () => setState(() => _items.removeAt(index)),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  bool _canSaveWith(List<Ingredient> ingredients) {
    final nameOk = _nameController.text.trim().isNotEmpty;
    final itemsOk =
        _items.isNotEmpty &&
        _items.every((row) {
          final ingredient =
              row.ingredient ?? _ingredientForRow(row, ingredients);
          return ingredient != null && (row.quantity ?? 0) > 0;
        });
    return nameOk && itemsOk;
  }

  Ingredient? _ingredientForRow(
    _MealItemRow row,
    List<Ingredient> ingredients,
  ) {
    if (row.ingredientId == null) return null;
    for (final ing in ingredients) {
      if (ing.id == row.ingredientId) return ing;
    }
    return null;
  }

  Future<void> _addItemRow() async {
    final selected = await _pickIngredient(context);
    if (selected != null) {
      setState(() {
        _items.add(
          _MealItemRow(ingredientId: selected.id, ingredient: selected),
        );
      });
    }
  }

  Future<Ingredient?> _pickIngredient(BuildContext context) {
    return Navigator.of(context).push<Ingredient>(
      MaterialPageRoute(builder: (_) => const PickIngredientPage()),
    );
  }

  Future<void> _onSave(List<Ingredient> ingredients) async {
    if (!_formKey.currentState!.validate()) return;
    if (_items.isEmpty) {
      _showError('Add at least one ingredient to the meal');
      return;
    }
    for (final row in _items) {
      row.ingredient ??= _ingredientForRow(row, ingredients);
    }
    final missingIngredient = _items.any((row) => row.ingredient == null);
    final missingQuantity = _items.any((row) => row.quantity == null);
    if (missingIngredient || missingQuantity) {
      _showError('Each ingredient row must have ingredient and amount');
      return;
    }
    setState(() {
      _saving = true;
    });
    try {
      final mealRepo = await ref.read(mealRepositoryProvider.future);
      final mealItems = _items.asMap().entries.map((entry) {
        final row = entry.value;
        return MealItem(
          ingredientId: row.ingredient!.id!,
          quantity: row.quantity!,
          grams: row.quantity!,
        );
      }).toList();
      final mealUnits = [
        const MealUnit(label: '100g', grams: 100, isDefault: true),
      ];
      final meal = Meal(
        id: widget.meal?.id,
        name: _nameController.text.trim(),
        items: mealItems,
        units: mealUnits,
        isFavorite: _favorite,
      );
      await mealRepo.upsert(meal);

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      _showError('Failed to save: $e');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _MealItemRow {
  int? ingredientId;
  Ingredient? ingredient;
  double? quantity;

  _MealItemRow({this.ingredientId, this.quantity, this.ingredient});
}

class _MealItemEditor extends StatefulWidget {
  const _MealItemEditor({
    super.key,
    required this.row,
    required this.ingredients,
    required this.onPickIngredient,
    required this.onRemove,
  });

  final _MealItemRow row;
  final List<Ingredient> ingredients;
  final Future<Ingredient?> Function() onPickIngredient;
  final VoidCallback onRemove;

  @override
  State<_MealItemEditor> createState() => _MealItemEditorState();
}

class _MealItemEditorState extends State<_MealItemEditor> {
  late TextEditingController _quantityController;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(
      text: widget.row.quantity?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Ingredient? resolvedIngredient =
        widget.row.ingredient ??
        _ingredientForRow(widget.row, widget.ingredients);
    if (resolvedIngredient != null) {
      widget.row.ingredient = resolvedIngredient;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    resolvedIngredient?.name ?? 'No ingredient selected',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final selected = await widget.onPickIngredient();
                    if (selected != null && mounted) {
                      setState(() {
                        widget.row.ingredient = selected;
                        widget.row.ingredientId = selected.id;
                      });
                    }
                  },
                  icon: const Icon(Icons.search),
                  label: Text(
                    widget.row.ingredient == null ? 'Select' : 'Change',
                  ),
                ),
              ],
            ),
            if (widget.row.ingredient == null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Ingredient is required',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _quantityController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: _quantityLabel()),
              onChanged: (v) {
                widget.row.quantity = double.tryParse(v);
              },
              validator: (v) {
                if (widget.row.ingredient == null) {
                  return 'Select ingredient first';
                }
                if (v == null || double.tryParse(v) == null) {
                  return 'Enter amount';
                }
                return null;
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: widget.onRemove,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _quantityLabel() {
    final ingredient = widget.row.ingredient;
    if (ingredient == null) return 'Quantity';
    return ingredient.baseUnit == BaseUnitType.volume
        ? 'Quantity (ml)'
        : 'Quantity (g)';
  }

  Ingredient? _ingredientForRow(
    _MealItemRow row,
    List<Ingredient> ingredients,
  ) {
    if (row.ingredientId == null) return null;
    for (final ing in ingredients) {
      if (ing.id == row.ingredientId) return ing;
    }
    return null;
  }
}
