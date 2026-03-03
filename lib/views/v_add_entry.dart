import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/ingredients/ingredients_search_provider.dart';
import '../features/meals/meals_search_provider.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';
import '../providers/services.dart';

class AddEntryPage extends ConsumerStatefulWidget {
  const AddEntryPage({super.key, required this.date});

  final DateTime date;

  @override
  ConsumerState<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends ConsumerState<AddEntryPage> {
  bool _ingredientMode = true;
  String _query = '';
  Ingredient? _selectedIngredient;
  Meal? _selectedMeal;
  final TextEditingController _amountController = TextEditingController(
    text: '100',
  );
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final ingredientResults = ref.watch(
      ingredientsSearchProvider(_query.isEmpty ? null : _query),
    );
    final mealResults = ref.watch(
      mealsSearchProvider(_query.isEmpty ? null : _query),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Add Entry')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ToggleButtons(
              isSelected: [_ingredientMode, !_ingredientMode],
              onPressed: _saving
                  ? null
                  : (index) {
                      setState(() {
                        _ingredientMode = index == 0;
                        _selectedIngredient = null;
                        _selectedMeal = null;
                      });
                    },
              children: const [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Ingredient'),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Meal'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search by name or EAN',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _ingredientMode
                  ? _buildIngredientList(ingredientResults)
                  : _buildMealList(mealResults),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _onSave,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Save entry'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientList(AsyncValue<List<Ingredient>> value) {
    return value.when(
      data: (items) => ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final ingredient = items[index];
          final selected = _selectedIngredient?.id == ingredient.id;
          return ListTile(
            title: Text(ingredient.name),
            subtitle: Text(
              '${ingredient.per100.energyKcal.toStringAsFixed(0)} kcal / 100${ingredient.baseUnit == BaseUnitType.weight ? 'g' : 'ml'}',
            ),
            trailing: ingredient.isFavorite
                ? const Icon(Icons.star, color: Colors.amber)
                : null,
            selected: selected,
            onTap: () => setState(() => _selectedIngredient = ingredient),
          );
        },
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) =>
          Center(child: Text('Failed to load ingredients: $err')),
    );
  }

  Widget _buildMealList(AsyncValue<List<Meal>> value) {
    return value.when(
      data: (items) => ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final meal = items[index];
          final selected = _selectedMeal?.id == meal.id;
          return ListTile(
            title: Text(meal.name),
            trailing: meal.isFavorite
                ? const Icon(Icons.star, color: Colors.amber)
                : null,
            selected: selected,
            onTap: () => setState(() => _selectedMeal = meal),
          );
        },
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load meals: $err')),
    );
  }

  Future<void> _onSave() async {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      _showMessage('Enter a valid amount');
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final diaryService = await ref.read(diaryServiceProvider.future);
      if (_ingredientMode) {
        if (_selectedIngredient == null) {
          _showMessage('Select an ingredient');
        } else {
          final unit = _firstOrDefault(
            _selectedIngredient!.units,
            (u) => u.isDefault,
          );
          await diaryService.logIngredient(
            date: widget.date,
            ingredientId: _selectedIngredient!.id!,
            amount: amount,
            unitLabel: unit?.label,
          );
          if (mounted) Navigator.of(context).pop(true);
        }
      } else {
        if (_selectedMeal == null) {
          _showMessage('Select a meal');
        } else {
          final unit = _firstOrDefault(
            _selectedMeal!.units,
            (u) => u.isDefault,
          );
          await diaryService.logMeal(
            date: widget.date,
            mealId: _selectedMeal!.id!,
            amount: amount,
            unitLabel: unit?.label,
          );
          if (mounted) Navigator.of(context).pop(true);
        }
      }
    } catch (e) {
      _showMessage('Failed to save: $e');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  T? _firstOrDefault<T>(List<T> items, bool Function(T) predicate) {
    for (final item in items) {
      if (predicate(item)) return item;
    }
    return items.isNotEmpty ? items.first : null;
  }
}
