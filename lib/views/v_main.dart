import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../features/entries/daily_entries_provider.dart';
import '../features/daily/daily_summary.dart';
import '../features/daily/daily_summary_provider.dart';
import '../features/ingredients/ingredients_search_provider.dart';
import '../features/meals/meals_search_provider.dart';
import '../features/settings/limit_provider.dart';
import '../features/statistics/statistics_provider.dart';
import '../models/diary_entry.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';
import '../utils/nutrient_calculator.dart';
import '../providers/repositories.dart';
import '../providers/services.dart';
import '../router/app_router.dart';
import 'v_scan_barcode.dart';

class VMain extends ConsumerStatefulWidget {
  const VMain({super.key});
  @override
  ConsumerState<VMain> createState() => _VMainState();
}

class _VMainState extends ConsumerState<VMain> {
  late DateTime _selectedDate;
  int _currentIndex = 0;
  bool _libraryIngredientMode = true;
  String _libraryQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(dailySummaryProvider(_selectedDate));
    final entriesAsync = ref.watch(dailyEntriesProvider(_selectedDate));

    final isStatisticsTab = _currentIndex == 0;
    final isDiaryTab = _currentIndex == 1;
    final isLibraryTab = _currentIndex == 2;
    final diaryEditable = _isEditableDay(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Calorie Diary'),
      ),
      floatingActionButton: isDiaryTab
          ? (diaryEditable
                ? FloatingActionButton(
                    onPressed: _openAddEntry,
                    child: const Icon(Icons.add),
                  )
                : null)
          : isLibraryTab
              ? FloatingActionButton(
                  onPressed: _openAddLibraryItem,
                  child: const Icon(Icons.add),
                )
              : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Statistics',
          ),
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Diary',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _buildTabContent(
          isDiaryTab: isDiaryTab,
          summaryAsync: summaryAsync,
          entriesAsync: entriesAsync,
          isStatisticsTab: isStatisticsTab,
        ),
      ),
    );
  }

  Widget _buildTabContent({
    required bool isDiaryTab,
    required bool isStatisticsTab,
    required AsyncValue<dynamic> summaryAsync,
    required AsyncValue<List<DiaryEntry>> entriesAsync,
  }) {
    if (isStatisticsTab) {
      return const _StatisticsView();
    }
    if (!isDiaryTab && _currentIndex == 2) {
      return _LibraryView(
        ingredientMode: _libraryIngredientMode,
        query: _libraryQuery,
        onToggleMode: (value) {
          setState(() {
            _libraryIngredientMode = value;
          });
        },
        onQueryChanged: (value) {
          setState(() {
            _libraryQuery = value;
          });
        },
        onEditIngredient: _openEditIngredient,
        onEditMeal: _openEditMeal,
        onDeleteIngredient: _deleteIngredient,
        onDeleteMeal: _deleteMeal,
        onRefresh: _refreshLibrary,
        enableCamera: !kIsWeb && (Platform.isAndroid || Platform.isIOS),
      );
    }
    if (!isDiaryTab && _currentIndex == 3) {
      return _SettingsView(date: DateTime.now());
    }
    return summaryAsync.when(
      data: (summary) => _DailySummaryCard(
        date: _selectedDate,
        energyKcal: summary.energyKcal,
        limitKcal: summary.limitKcal,
        carbs: summary.carbs,
        sugars: summary.sugars,
        protein: summary.protein,
        fat: summary.fat,
        fiber: summary.fiber,
        salt: summary.salt,
        onPrev: _prevDay,
        onNext: _nextDay,
        onToday: _goToday,
        entries: entriesAsync,
        editable: _isEditableDay(_selectedDate),
        onEditEntry: _editDiaryEntry,
        onDeleteEntry: _deleteDiaryEntry,
        onChangeEntryItem: _changeDiaryEntryItem,
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          Center(child: Text('Failed to load summary: $error')),
    );
  }

  void _prevDay() {
    setState(() {
      _selectedDate = _selectedDate.subtract(const Duration(days: 1));
    });
  }

  void _nextDay() {
    setState(() {
      _selectedDate = _selectedDate.add(const Duration(days: 1));
    });
  }

  void _goToday() {
    setState(() {
      _selectedDate = DateTime.now();
    });
    _refreshCurrentDayData();
  }

  void _refreshCurrentDayData() {
    final targetDate = _selectedDate;
    ref.invalidate(dailySummaryProvider(targetDate));
    ref.invalidate(dailyEntriesProvider(targetDate));
    ref.invalidate(monthlyCalorieStatsProvider);
  }

  String _entryTypeLabel(DiaryEntryType type) {
    switch (type) {
      case DiaryEntryType.ingredient:
        return 'Ingredient';
      case DiaryEntryType.meal:
        return 'Meal';
    }
  }

  bool _isEditableDay(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = today.difference(target).inDays;
    return difference >= -1 && difference <= 1;
  }

  Future<void> _openAddEntry() async {
    final result = await context.push<bool>(
      Routes.addEntry,
      extra: _selectedDate,
    );
    if (result == true && mounted) {
      _refreshCurrentDayData();
    }
  }

  Future<void> _editDiaryEntry(DiaryEntry entry) async {
    if (entry.id == null || !_isEditableDay(entry.localDate)) return;
    final controller = TextEditingController(
      text: entry.amount.toStringAsFixed(
        entry.amount.truncateToDouble() == entry.amount ? 0 : 2,
      ),
    );

    final newAmount = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit consumed amount'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final parsed = double.tryParse(controller.text.trim());
                if (parsed == null || parsed <= 0) {
                  return;
                }
                Navigator.of(context).pop(parsed);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (newAmount == null) return;

    final diaryService = await ref.read(diaryServiceProvider.future);
    await diaryService.updateEntryAmount(entryId: entry.id!, amount: newAmount);
    if (!mounted) return;
    _refreshCurrentDayData();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Entry updated')));
  }

  Future<void> _changeDiaryEntryItem(DiaryEntry entry) async {
    if (entry.id == null || !_isEditableDay(entry.localDate)) return;
    if (entry.type == DiaryEntryType.ingredient) {
      final ingredient =
          await _pickIngredient(initialQuery: '', title: 'Change ingredient');
      if (ingredient == null) return;
      final diaryService = await ref.read(diaryServiceProvider.future);
      await diaryService.updateEntryIngredient(
        entryId: entry.id!,
        ingredientId: ingredient.id!,
        amount: entry.amount,
        unitLabel: null,
        dayLimitSnapshot: entry.dayLimitKcalSnapshot,
        entryDate: entry.localDate,
      );
    } else {
      final meal = await _pickMeal(initialQuery: '', title: 'Change meal');
      if (meal == null) return;
      final diaryService = await ref.read(diaryServiceProvider.future);
      await diaryService.updateEntryMeal(
        entryId: entry.id!,
        mealId: meal.id!,
        amount: entry.amount,
        unitLabel: null,
        dayLimitSnapshot: entry.dayLimitKcalSnapshot,
        entryDate: entry.localDate,
      );
    }

    if (!mounted) return;
    _refreshCurrentDayData();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Entry changed')));
  }

  Future<void> _deleteDiaryEntry(DiaryEntry entry) async {
    if (entry.id == null || !_isEditableDay(entry.localDate)) return;
    final confirmed = await _confirmDelete(
      'Delete entry "${_entryTypeLabel(entry.type)}"?',
    );
    if (confirmed != true) return;
    final diaryService = await ref.read(diaryServiceProvider.future);
    await diaryService.deleteEntry(entryId: entry.id!);
    if (!mounted) return;
    _refreshCurrentDayData();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Entry deleted')));
  }

  Future<Ingredient?> _pickIngredient({
    required String initialQuery,
    required String title,
  }) async {
    final repo = await ref.read(ingredientRepositoryProvider.future);
    if (!mounted) return null;
    return showModalBottomSheet<Ingredient>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        String query = initialQuery;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: MediaQuery.of(context).viewInsets.add(
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search ingredient',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        setModalState(() => query = value.trim()),
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<List<Ingredient>>(
                    future: repo.search(
                      query: query.isEmpty ? null : query,
                      favoritesFirst: true,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        );
                      }
                      final items = snapshot.data ?? [];
                      if (items.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No ingredients found'),
                        );
                      }
                      return SizedBox(
                        height: 300,
                        child: ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return ListTile(
                              title: Text(item.name),
                              subtitle: Text(
                                '${item.per100.energyKcal.toStringAsFixed(0)} kcal/100${item.baseUnit == BaseUnitType.weight ? 'g' : 'ml'}',
                              ),
                              trailing: item.isFavorite
                                  ? const Icon(Icons.star, color: Colors.amber)
                                  : null,
                              onTap: () => Navigator.of(context).pop(item),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<Meal?> _pickMeal({
    required String initialQuery,
    required String title,
  }) async {
    final repo = await ref.read(mealRepositoryProvider.future);
    if (!mounted) return null;
    return showModalBottomSheet<Meal>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        String query = initialQuery;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: MediaQuery.of(context).viewInsets.add(
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search meal',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        setModalState(() => query = value.trim()),
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<List<Meal>>(
                    future: repo.search(
                      query: query.isEmpty ? null : query,
                      favoritesFirst: true,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        );
                      }
                      final items = snapshot.data ?? [];
                      if (items.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No meals found'),
                        );
                      }
                      return SizedBox(
                        height: 300,
                        child: ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return ListTile(
                              title: Text(item.name),
                              trailing: item.isFavorite
                                  ? const Icon(Icons.star, color: Colors.amber)
                                  : null,
                              onTap: () => Navigator.of(context).pop(item),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openAddLibraryItem() async {
    if (_libraryIngredientMode) {
      await _openEditIngredient(null);
    } else {
      await _openEditMeal(null);
    }
  }

  Future<void> _openEditIngredient(Ingredient? ingredient) async {
    final result = await context.push<bool>(
      Routes.editIngredient,
      extra: ingredient,
    );
    if (result == true && mounted) {
      _refreshLibrary();
    }
  }

  Future<void> _openEditMeal(Meal? meal) async {
    final result = await context.push<bool>(Routes.editMeal, extra: meal);
    if (result == true && mounted) {
      _refreshLibrary();
    }
  }

  Future<void> _deleteIngredient(Ingredient ingredient) async {
    final confirmed = await _confirmDelete(
      'Delete ingredient "${ingredient.name}"?',
    );
    if (confirmed != true) return;
    final repo = await ref.read(ingredientRepositoryProvider.future);
    try {
      await repo.delete(ingredient.id!);
      _refreshLibrary();
    } catch (_) {
      final usage =
          await repo.ingredientUsageInMeals(ingredient.id!, limit: 3);
      if (!mounted) return;
      final remaining = usage.totalCount - usage.mealNames.length;
      final examples = usage.mealNames.join(', ');
      final message = usage.totalCount == 0
          ? 'Ingredient is used in meals and cannot be deleted.'
          : remaining > 0
              ? 'Ingredient is used in: $examples and $remaining more.'
              : usage.mealNames.isNotEmpty
                  ? 'Ingredient is used in: $examples.'
                  : 'Ingredient is used in meals and cannot be deleted.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _deleteMeal(Meal meal) async {
    final confirmed = await _confirmDelete('Delete meal "${meal.name}"?');
    if (confirmed != true) return;
    final repo = await ref.read(mealRepositoryProvider.future);
    await repo.delete(meal.id!);
    _refreshLibrary();
  }

  Future<bool?> _confirmDelete(String message) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm delete'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _refreshLibrary() {
    ref.invalidate(
      ingredientsSearchProvider(_libraryQuery.isEmpty ? null : _libraryQuery),
    );
    ref.invalidate(
      mealsSearchProvider(_libraryQuery.isEmpty ? null : _libraryQuery),
    );
  }
}

class _DailySummaryCard extends ConsumerWidget {
  final DateTime date;
  final double energyKcal;
  final int? limitKcal;
  final double carbs;
  final double sugars;
  final double protein;
  final double fat;
  final double fiber;
  final double salt;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final AsyncValue<List<DiaryEntry>> entries;
  final bool editable;
  final ValueChanged<DiaryEntry> onEditEntry;
  final ValueChanged<DiaryEntry> onDeleteEntry;
  final Future<void> Function(DiaryEntry) onChangeEntryItem;

  const _DailySummaryCard({
    required this.date,
    required this.energyKcal,
    required this.limitKcal,
    required this.carbs,
    required this.sugars,
    required this.protein,
    required this.fat,
    required this.fiber,
    required this.salt,
    required this.onPrev,
    required this.onNext,
    required this.onToday,
    required this.entries,
    required this.editable,
    required this.onEditEntry,
    required this.onDeleteEntry,
    required this.onChangeEntryItem,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final limit = limitKcal ?? 0;
    final remaining = limit > 0
        ? (limit - energyKcal).clamp(-double.infinity, double.infinity)
        : null;
    final calorieColor = _calorieColor(theme, limit);

    return Card(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: onPrev,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Center(
                    child: TextButton(
                      onPressed: onToday,
                      child: Text(
                        _formatDate(date),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Calories', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    energyKcal.toStringAsFixed(0),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: calorieColor,
                    ),
                  ),
                  Text(
                    '/ ${limitKcal ?? 0} kcal',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  if (remaining != null)
                    Text(
                      '${remaining >= 0 ? '+' : ''}${remaining.toStringAsFixed(0)} left',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: remaining >= 0
                            ? Colors.greenAccent
                            : theme.colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  _metricChip('Sugars', sugars),
                  _metricChip('Carbs', carbs),
                  _metricChip('Protein', protein),
                  _metricChip('Fat', fat),
                  _metricChip('Fiber', fiber),
                  _metricChip('Salt', salt),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Entries', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            entries.when(
              data: (items) {
                if (items.isEmpty) return const Text('No entries yet');
                return FutureBuilder<List<dynamic>>(
                  future: Future.wait([
                    ref
                        .read(ingredientRepositoryProvider.future)
                        .then((repo) => repo.search(query: null)),
                    ref
                        .read(mealRepositoryProvider.future)
                        .then((repo) => repo.search(query: null)),
                  ]),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator(minHeight: 2);
                    }
                    final ingredients =
                        snapshot.data?[0] as List<Ingredient>? ?? [];
                    final meals = snapshot.data?[1] as List<Meal>? ?? [];
                    final ingredientMap = {
                      for (var ing in ingredients) ing.id!: ing,
                    };
                    final mealMap = {for (var meal in meals) meal.id!: meal};

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final e = items[index];
                        final name = e.type == DiaryEntryType.ingredient
                            ? ingredientMap[e.itemId]?.name ?? 'Ingredient'
                            : mealMap[e.itemId]?.name ?? 'Meal';
                        final quantityLabel = _quantityLabel(e);
                        final sugarsChip = e.snapshot.sugars > 0
                            ? Chip(
                                label: Text(
                                  'Sugars: ${e.snapshot.sugars.toStringAsFixed(1)}g',
                                ),
                              )
                            : null;
                        final tile = ListTile(
                          dense: true,
                          title: Text('$name $quantityLabel'),
                          subtitle: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Chip(
                                label: Text(
                                  '${e.snapshot.energyKcal.toStringAsFixed(0)} kcal',
                                ),
                              ),
                              if (sugarsChip != null) sugarsChip,
                            ],
                          ),
                          trailing: editable
                              ? null
                              : const Icon(Icons.lock, size: 16),
                          enabled: editable,
                          onTap: editable ? () => onEditEntry(e) : null,
                        );

                        if (!editable) return tile;

                        return Slidable(
                          key: ValueKey('entry-${e.id ?? index}'),
                          enabled: editable,
                          endActionPane: ActionPane(
                            motion: const DrawerMotion(),
                            extentRatio: 0.4,
                            children: [
                              SlidableAction(
                                onPressed: (_) => onChangeEntryItem(e),
                                icon: Icons.swap_horiz,
                                label: 'Change',
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                              ),
                              SlidableAction(
                                onPressed: (_) => onDeleteEntry(e),
                                icon: Icons.delete_outline,
                                label: 'Delete',
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.error,
                              ),
                            ],
                          ),
                          child: tile,
                        );
                      },
                    );
                  },
                );
              },
              loading: () => const LinearProgressIndicator(minHeight: 2),
              error: (err, _) => Text('Failed to load entries: $err'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricChip(String label, double value) {
    return Chip(label: Text('$label: ${value.toStringAsFixed(1)}g'));
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Color _calorieColor(ThemeData theme, int limit) {
    if (limit <= 0) {
      return theme.textTheme.displaySmall?.color ?? theme.colorScheme.primary;
    }
    final thresholdYellow = limit * 0.9;
    if (energyKcal < thresholdYellow) return Colors.greenAccent;
    if (energyKcal < limit) return Colors.amber;
    return theme.colorScheme.error;
  }

  String _quantityLabel(DiaryEntry entry) {
    String amountLabel(double value) {
      return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1);
    }

    if (entry.grams != null && entry.grams! > 0) {
      return '${amountLabel(entry.amount)} g';
    }
    if (entry.milliliters != null && entry.milliliters! > 0) {
      return '${amountLabel(entry.amount)} ml';
    }
    if (entry.unitLabel != null) {
      return '${amountLabel(entry.amount)} ${entry.unitLabel}';
    }
    return amountLabel(entry.amount);
  }
}

class _StatisticsView extends ConsumerWidget {
  const _StatisticsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(monthlyCalorieStatsProvider);

    return statsAsync.when(
      data: (summaries) {
        if (summaries.isEmpty) {
          return const Center(child: Text('No statistics available yet.'));
        }
        return _StatisticsBody(summaries: summaries);
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Text('Failed to load statistics: $error'),
      ),
    );
  }
}

class _StatisticsBody extends StatelessWidget {
  const _StatisticsBody({required this.summaries});

  final List<DailySummary> summaries;

  static const Color _underLimitColor = Color(0xFF43A047);
  static const Color _nearLimitColor = Color(0xFFFFB300);
  static const Color _slightlyOverColor = Color(0xFFFF7043);

  @override
  Widget build(BuildContext context) {
    final todaySummary = _summaryFor(DateTime.now());
    final average = summaries.isEmpty
        ? 0.0
        : summaries
                .map((s) => s.energyKcal)
                .reduce((value, element) => value + element) /
            summaries.length;
    final highest = summaries.isEmpty
        ? null
        : summaries.reduce(
            (curr, next) =>
                curr.energyKcal >= next.energyKcal ? curr : next,
          );
    final lowest = summaries.isEmpty
        ? null
        : summaries.reduce(
            (curr, next) =>
                curr.energyKcal <= next.energyKcal ? curr : next,
          );
    final onTargetDays = summaries.where((s) {
      final limit = s.limitKcal ?? 0;
      return limit > 0 && s.energyKcal <= limit;
    }).length;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        _StatisticsCard(
          title: "Today's calories",
          subtitle: 'Consumed vs remaining',
          child: _buildTodayPie(context, todaySummary),
        ),
        const SizedBox(height: 16),
        _StatisticsCard(
          title: 'Last 30 days',
          subtitle: 'Daily intake compared to limits',
          child: _buildMonthlyBarChart(context),
        ),
        const SizedBox(height: 16),
        _StatisticsCard(
          title: 'Insights',
          child: _buildInsights(
            context,
            average: average,
            highest: highest,
            lowest: lowest,
            onTargetDays: onTargetDays,
          ),
        ),
      ],
    );
  }

  DailySummary? _summaryFor(DateTime date) {
    for (final summary in summaries.reversed) {
      if (_isSameDay(summary.date, date)) {
        return summary;
      }
    }
    return null;
  }

  Widget _buildTodayPie(BuildContext context, DailySummary? summary) {
    if (summary == null) {
      return const Text('No entries logged for today yet.');
    }
    final limit = summary.limitKcal ?? 0;
    if (limit <= 0) {
      return const Text(
        'Set a daily calorie limit to visualise remaining calories.',
      );
    }
    final theme = Theme.of(context);
    final consumed =
        summary.energyKcal.clamp(0, double.infinity).toDouble();
    final withinLimit = math.min(consumed, limit.toDouble()).toDouble();
    final remaining = math.max(limit - consumed, 0).toDouble();
    final over = math.max(consumed - limit, 0).toDouble();

    final sections = <PieChartSectionData>[];
    if (withinLimit > 0) {
      sections.add(
        PieChartSectionData(
          value: withinLimit,
          color: theme.colorScheme.primary,
          title: '',
          radius: 60,
        ),
      );
    }
    if (remaining > 0) {
      sections.add(
        PieChartSectionData(
          value: remaining,
          color: Colors.greenAccent.shade400,
          title: '',
          radius: 60,
        ),
      );
    }
    if (over > 0) {
      sections.add(
        PieChartSectionData(
          value: over,
          color: theme.colorScheme.error,
          title: '',
          radius: 60,
        ),
      );
    }
    if (sections.isEmpty) {
      sections.add(
        PieChartSectionData(
          value: 1,
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
          title: '',
          radius: 60,
        ),
      );
    }

    final legendEntries = <_LegendEntry>[
      _LegendEntry(
        color: theme.colorScheme.primary,
        label: 'Consumed',
        value: '${consumed.toStringAsFixed(0)} kcal',
      ),
    ];
    if (remaining > 0) {
      legendEntries.add(
        _LegendEntry(
          color: Colors.greenAccent.shade400,
          label: 'Remaining',
          value: '${remaining.toStringAsFixed(0)} kcal',
        ),
      );
    }
    if (over > 0) {
      legendEntries.add(
        _LegendEntry(
          color: theme.colorScheme.error,
          label: 'Over limit',
          value: '${over.toStringAsFixed(0)} kcal',
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 48,
                  sections: sections,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${consumed.toStringAsFixed(0)} kcal',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'of $limit kcal',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildLegend(legendEntries),
      ],
    );
  }

  Widget _buildMonthlyBarChart(BuildContext context) {
    if (summaries.isEmpty) {
      return const Text('No diary entries recorded in the last 30 days.');
    }
    final theme = Theme.of(context);
    final bars = <BarChartGroupData>[];
    double maxY = 0;
    for (var i = 0; i < summaries.length; i++) {
      final summary = summaries[i];
      maxY = math.max(maxY, summary.energyKcal);
      if (summary.limitKcal != null) {
        maxY = math.max(maxY, summary.limitKcal!.toDouble());
      }
      bars.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: summary.energyKcal,
              width: 12,
              borderRadius: BorderRadius.circular(4),
              color: _barColor(summary, theme),
            ),
          ],
        ),
      );
    }
    if (maxY == 0) {
      maxY = 100;
    }
    final interval = _axisInterval(maxY);

    return Column(
      children: [
        SizedBox(
          height: 260,
          child: BarChart(
            BarChartData(
              maxY: maxY * 1.2,
              alignment: BarChartAlignment.spaceAround,
              barGroups: bars,
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: interval.toDouble(),
              ),
              titlesData: FlTitlesData(
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    getTitlesWidget: (value, meta) {
                      final intValue = value.toInt();
                      if (intValue % interval != 0) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        '$intValue',
                        style: Theme.of(context).textTheme.bodySmall,
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 ||
                          index >= summaries.length ||
                          index % 5 != 0) {
                        return const SizedBox.shrink();
                      }
                      final date = summaries[index].date;
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${date.day}.${date.month}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final summary = summaries[group.x.toInt()];
                    final limit = summary.limitKcal ?? 0;
                    final label = _formatLongDate(summary.date);
                    final diff = limit > 0 ? summary.energyKcal - limit : null;
                    final diffLabel = diff == null
                        ? ''
                        : diff == 0
                            ? '\nOn target'
                            : '\n${diff > 0 ? '+' : ''}${diff.toStringAsFixed(0)} kcal';
                    return BarTooltipItem(
                      '$label\n${summary.energyKcal.toStringAsFixed(0)} kcal'
                      '${limit > 0 ? '\nLimit: $limit kcal' : ''}'
                      '$diffLabel',
                      TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildLegend([
          _LegendEntry(
            color: _underLimitColor,
            label: '< 90%',
            value: 'Comfortably below limit',
          ),
          _LegendEntry(
            color: _nearLimitColor,
            label: '90-100%',
            value: 'Close to the limit',
          ),
          _LegendEntry(
            color: _slightlyOverColor,
            label: '100-110%',
            value: 'Slightly over',
          ),
          _LegendEntry(
            color: theme.colorScheme.error,
            label: '> 110%',
            value: 'Over limit',
          ),
        ]),
      ],
    );
  }

  Widget _buildInsights(
    BuildContext context, {
    required double average,
    required DailySummary? highest,
    required DailySummary? lowest,
    required int onTargetDays,
  }) {
    if (summaries.isEmpty) {
      return const Text('Add diary entries to unlock insights.');
    }

    return Column(
      children: [
        _InsightTile(
          icon: Icons.trending_up,
          color: Theme.of(context).colorScheme.primary,
          title: 'Average intake',
          subtitle: 'Last 30 days',
          value: '${average.toStringAsFixed(0)} kcal',
        ),
        const Divider(),
        _InsightTile(
          icon: Icons.check_circle_outline,
          color: Colors.green,
          title: 'Days on target',
          subtitle: 'At or below limit',
          value: '$onTargetDays/${summaries.length}',
        ),
        if (highest != null) ...[
          const Divider(),
          _InsightTile(
            icon: Icons.local_fire_department,
            color: Theme.of(context).colorScheme.error,
            title: 'Highest day',
            subtitle: _formatLongDate(highest.date),
            value: '${highest.energyKcal.toStringAsFixed(0)} kcal',
          ),
        ],
        if (lowest != null) ...[
          const Divider(),
          _InsightTile(
            icon: Icons.emoji_events_outlined,
            color: Colors.blueGrey,
            title: 'Lightest day',
            subtitle: _formatLongDate(lowest.date),
            value: '${lowest.energyKcal.toStringAsFixed(0)} kcal',
          ),
        ],
      ],
    );
  }

  Widget _buildLegend(List<_LegendEntry> entries) {
    if (entries.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: entries
          .map(
            (entry) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: entry.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text('${entry.label}: ${entry.value}'),
              ],
            ),
          )
          .toList(),
    );
  }

  Color _barColor(DailySummary summary, ThemeData theme) {
    final limit = summary.limitKcal ?? 0;
    if (limit <= 0) {
      return theme.colorScheme.secondary;
    }
    final ratio = summary.energyKcal / limit;
    if (ratio < 0.9) return _underLimitColor;
    if (ratio <= 1.0) return _nearLimitColor;
    if (ratio <= 1.1) return _slightlyOverColor;
    return theme.colorScheme.error;
  }

  int _axisInterval(double maxY) {
    if (maxY <= 400) return 100;
    if (maxY <= 800) return 200;
    if (maxY <= 1500) return 300;
    return 500;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatLongDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }
}

class _StatisticsCard extends StatelessWidget {
  const _StatisticsCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        foregroundColor: color,
        child: Icon(icon),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(subtitle),
      trailing: Text(
        value,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _LegendEntry {
  const _LegendEntry({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;
}

class _SettingsView extends ConsumerStatefulWidget {
  const _SettingsView({required this.date});

  final DateTime date;

  @override
  ConsumerState<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<_SettingsView> {
  final TextEditingController _kcalController = TextEditingController();
  bool _dirty = false;

  @override
  void dispose() {
    _kcalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final limitAsync = ref.watch(dailyLimitForDateProvider(widget.date));

    // Listener removed (not needed for now).

    return limitAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load limit: $err')),
      data: (limit) {
        if (!_dirty && limit?.kcal != null) {
          _kcalController.text = limit!.kcal.toString();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily limit', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextFormField(
              controller: _kcalController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: false,
              ),
              decoration: const InputDecoration(
                labelText: 'kcal per day',
                suffixText: 'kcal',
              ),
              onChanged: (_) => setState(() => _dirty = true),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _canSave ? _save : null,
                icon: const Icon(Icons.save),
                label: const Text('Save'),
              ),
            ),
          ],
        );
      },
    );
  }

  bool get _canSave {
    final kcal = int.tryParse(_kcalController.text.trim());
    return kcal != null && kcal > 0;
  }

  Future<void> _save() async {
    final kcal = int.tryParse(_kcalController.text.trim());
    if (kcal == null || kcal <= 0) return;
    await ref.read(updateDailyLimitProvider((date: widget.date, kcal: kcal)));
    if (!mounted) return;
    setState(() {
      _dirty = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Daily limit saved')));
  }
}

class _LibraryView extends ConsumerWidget {
  const _LibraryView({
    required this.ingredientMode,
    required this.query,
    required this.onToggleMode,
    required this.onQueryChanged,
    required this.onEditIngredient,
    required this.onEditMeal,
    required this.onDeleteIngredient,
    required this.onDeleteMeal,
    required this.onRefresh,
    required this.enableCamera,
  });

  final bool ingredientMode;
  final String query;
  final ValueChanged<bool> onToggleMode;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<Ingredient?> onEditIngredient;
  final ValueChanged<Meal?> onEditMeal;
  final ValueChanged<Ingredient> onDeleteIngredient;
  final ValueChanged<Meal> onDeleteMeal;
  final VoidCallback onRefresh;
  final bool enableCamera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ingredientsAsync = ref.watch(
      ingredientsSearchProvider(query.isEmpty ? null : query),
    );
    final mealsAsync = ref.watch(
      mealsSearchProvider(query.isEmpty ? null : query),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ChoiceChip(
              label: const Text('Ingredients'),
              selected: ingredientMode,
              onSelected: (selected) {
                if (selected) onToggleMode(true);
              },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Meals'),
              selected: !ingredientMode,
              onSelected: (selected) {
                if (selected) onToggleMode(false);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            labelText: 'Search library',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: enableCamera
                ? IconButton(
                    icon: const Icon(Icons.photo_camera_outlined),
                    onPressed: () async {
                      final code = await Navigator.of(context).push<String>(
                        MaterialPageRoute(
                          builder: (_) => const ScanBarcodePage(),
                        ),
                      );
                      if (code != null) {
                        onQueryChanged(code);
                      }
                    },
                  )
                : null,
          ),
          onChanged: onQueryChanged,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ingredientMode
              ? _LibraryList<Ingredient>(
                  asyncValue: ingredientsAsync,
                  titleBuilder: (item) =>
                      item.isFavorite ? '★ ${item.name}' : item.name,
                  subtitleBuilder: (item) => Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Chip(
                        label: Text(
                          '${item.per100.energyKcal.toStringAsFixed(0)} kcal/100${item.baseUnit == BaseUnitType.weight ? 'g' : 'ml'}',
                        ),
                      ),
                      if (item.per100.sugars > 0)
                        Chip(
                          label: Text(
                            'Sugars: ${item.per100.sugars.toStringAsFixed(1)}g',
                          ),
                        ),
                    ],
                  ),
                  onEdit: (item) => onEditIngredient(item),
                  onDelete: (item) => onDeleteIngredient(item),
                  onRefresh: onRefresh,
                )
              : _LibraryList<Meal>(
                  asyncValue: mealsAsync,
                  titleBuilder: (item) =>
                      item.isFavorite ? '★ ${item.name}' : item.name,
                  subtitleBuilder: (meal) {
                    final ingredients = ingredientsAsync.value ?? [];
                    final lookup = {for (var ing in ingredients) ing.id!: ing};
                    final snapshot = NutrientCalculator.mealPer100Snapshot(
                      meal,
                      lookup,
                    );
                    if (snapshot == null) return const SizedBox.shrink();
                    return Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Chip(
                          label: Text(
                            '${snapshot.energyKcal.toStringAsFixed(0)} kcal/100g',
                          ),
                        ),
                        if (snapshot.sugars > 0)
                          Chip(
                            label: Text(
                              'Sugars: ${snapshot.sugars.toStringAsFixed(1)}g',
                            ),
                          ),
                      ],
                    );
                  },
                  onEdit: (item) => onEditMeal(item),
                  onDelete: (item) => onDeleteMeal(item),
                  onRefresh: onRefresh,
                ),
        ),
      ],
    );
  }
}

class _LibraryList<T> extends StatelessWidget {
  const _LibraryList({
    required this.asyncValue,
    required this.titleBuilder,
    required this.subtitleBuilder,
    required this.onEdit,
    required this.onDelete,
    required this.onRefresh,
  });

  final AsyncValue<List<T>> asyncValue;
  final String Function(T) titleBuilder;
  final Widget Function(T) subtitleBuilder;
  final ValueChanged<T> onEdit;
  final ValueChanged<T> onDelete;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return asyncValue.when(
      data: (items) {
        if (items.isEmpty) {
          return const Center(child: Text('No items found'));
        }
        return ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, idx) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            final tile = ListTile(
              title: Text(titleBuilder(item)),
              subtitle: subtitleBuilder(item),
              onTap: () => onEdit(item),
            );

            return Slidable(
              key: ValueKey('library-item-$index'),
              endActionPane: ActionPane(
                motion: const DrawerMotion(),
                extentRatio: 0.4,
                children: [
                  SlidableAction(
                    onPressed: (_) => onEdit(item),
                    icon: Icons.edit,
                    label: 'Edit',
                    backgroundColor: Theme.of(context).colorScheme.primary,
                  ),
                  SlidableAction(
                    onPressed: (_) => onDelete(item),
                    icon: Icons.delete_outline,
                    label: 'Delete',
                    backgroundColor: Theme.of(context).colorScheme.error,
                  ),
                ],
              ),
              child: tile,
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load: $err')),
    );
  }
}
