import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ingredient.dart';
import '../models/nutrients.dart';
import '../providers/repositories.dart';
import 'v_scan_barcode.dart';

class EditIngredientPage extends ConsumerStatefulWidget {
  const EditIngredientPage({super.key, this.ingredient});

  final Ingredient? ingredient;

  @override
  ConsumerState<EditIngredientPage> createState() => _EditIngredientPageState();
}

class _EditIngredientPageState extends ConsumerState<EditIngredientPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _eanController;
  late final TextEditingController _kcalController;
  late final TextEditingController _kjController;
  late final TextEditingController _fatController;
  late final TextEditingController _satFatController;
  late final TextEditingController _carbsController;
  late final TextEditingController _sugarsController;
  late final TextEditingController _fiberController;
  late final TextEditingController _proteinController;
  late final TextEditingController _saltController;
  BaseUnitType _baseUnit = BaseUnitType.weight;
  double _kcalValue = 0;
  bool _favorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ing = widget.ingredient;
    _nameController = TextEditingController(text: ing?.name ?? '');
    _eanController = TextEditingController(text: ing?.ean ?? '');
    _kcalController = TextEditingController(
      text: ing?.per100.energyKcal.toString() ?? '',
    );
    _kjController = TextEditingController(
      text: ing?.per100.energyKj.toString() ?? '',
    );
    _fatController = TextEditingController(
      text: ing?.per100.fat.toString() ?? '',
    );
    _satFatController = TextEditingController(
      text: ing?.per100.saturatedFat.toString() ?? '',
    );
    _carbsController = TextEditingController(
      text: ing?.per100.carbs.toString() ?? '',
    );
    _sugarsController = TextEditingController(
      text: ing?.per100.sugars.toString() ?? '',
    );
    _fiberController = TextEditingController(
      text: ing?.per100.fiber.toString() ?? '',
    );
    _proteinController = TextEditingController(
      text: ing?.per100.protein.toString() ?? '',
    );
    _saltController = TextEditingController(
      text: ing?.per100.salt.toString() ?? '',
    );
    _baseUnit = ing?.baseUnit ?? BaseUnitType.weight;
    _kcalValue = double.tryParse(_kcalController.text) ?? 0;
    _favorite = ing?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _eanController.dispose();
    _kcalController.dispose();
    _kjController.dispose();
    _fatController.dispose();
    _satFatController.dispose();
    _carbsController.dispose();
    _sugarsController.dispose();
    _fiberController.dispose();
    _proteinController.dispose();
    _saltController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // keep kJ in sync with kcal on rebuild
    _kjController.text = (_kcalValue * 4.184).toStringAsFixed(1);
    final cameraAvailable = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.ingredient == null ? 'Add Ingredient' : 'Edit Ingredient',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton.filled(
              onPressed: _canSubmit ? _onSave : null,
              icon: const Icon(Icons.check),
              tooltip: widget.ingredient == null ? 'Create' : 'Save changes',
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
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
                decoration: const InputDecoration(labelText: 'Name *'),
                onChanged: (_) => setState(() {}),
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Name is required'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _eanController,
                decoration: InputDecoration(
                  labelText: 'EAN (optional)',
                  suffixIcon: cameraAvailable
                      ? IconButton(
                          icon: const Icon(Icons.photo_camera_outlined),
                          onPressed: _saving
                              ? null
                              : () async {
                                  final code = await Navigator.of(context)
                                      .push<String>(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const ScanBarcodePage(),
                                        ),
                                      );
                                  if (code != null && mounted) {
                                    setState(() {
                                      _eanController.text = code;
                                    });
                                  }
                                },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Base unit:'),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('100g'),
                    selected: _baseUnit == BaseUnitType.weight,
                    onSelected: (v) {
                      setState(() {
                        _baseUnit = BaseUnitType.weight;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('100ml'),
                    selected: _baseUnit == BaseUnitType.volume,
                    onSelected: (v) {
                      setState(() {
                        _baseUnit = BaseUnitType.volume;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _nutrientField(
                      _kcalController,
                      _kcalLabel(),
                      isRequired: true,
                      onChanged: (value) {
                        setState(() {
                          _kcalValue = double.tryParse(value) ?? 0;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _kjController,
                      readOnly: true,
                      decoration: InputDecoration(labelText: _kjLabel()),
                    ),
                  ),
                ],
              ),
              _nutrientField(_fatController, _labelWithUnit('Fat', 'g')),
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _nutrientField(
                  _satFatController,
                  _labelWithUnit('Sat. fat', 'g'),
                ),
              ),
              _nutrientField(_carbsController, _labelWithUnit('Carbs', 'g')),
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _nutrientField(
                  _sugarsController,
                  _labelWithUnit('Sugars', 'g'),
                ),
              ),
              _nutrientField(_fiberController, _labelWithUnit('Fiber', 'g')),
              _nutrientField(
                _proteinController,
                _labelWithUnit('Protein', 'g'),
              ),
              _nutrientField(_saltController, _labelWithUnit('Salt', 'g')),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nutrientField(
    TextEditingController controller,
    String label, {
    bool isRequired = false,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: onChanged,
        validator: (v) {
          if (!isRequired) return null;
          if (v == null || v.isEmpty) return 'Required';
          return double.tryParse(v) == null ? 'Enter a number' : null;
        },
      ),
    );
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
    });
    try {
      final repo = await ref.read(ingredientRepositoryProvider.future);
      final energyKcal = double.parse(_kcalController.text);
      final energyKj = energyKcal * 4.184;
      _kjController.text = energyKj.toStringAsFixed(1);
      final per100 = Nutrients(
        energyKcal: energyKcal,
        energyKj: energyKj,
        fat: _parseOptional(_fatController.text),
        saturatedFat: _parseOptional(_satFatController.text),
        carbs: _parseOptional(_carbsController.text),
        sugars: _parseOptional(_sugarsController.text),
        fiber: _parseOptional(_fiberController.text),
        protein: _parseOptional(_proteinController.text),
        salt: _parseOptional(_saltController.text),
      );
      final units = <IngredientUnit>[
        IngredientUnit(
          label: '100g',
          unitType: IngredientUnitType.weight,
          grams: 100,
          isDefault: _baseUnit == BaseUnitType.weight,
        ),
      ];
      if (_baseUnit == BaseUnitType.volume) {
        units.add(
          IngredientUnit(
            label: '100ml',
            unitType: IngredientUnitType.volume,
            milliliters: 100,
            isDefault: true,
          ),
        );
      }
      final ingredient = Ingredient(
        id: widget.ingredient?.id,
        name: _nameController.text.trim(),
        ean: _eanController.text.trim().isEmpty
            ? null
            : _eanController.text.trim(),
        baseUnit: _baseUnit,
        per100: per100,
        units: units,
        isFavorite: _favorite,
      );
      await repo.upsert(ingredient);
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

  double _parseOptional(String value) {
    if (value.isEmpty) return 0;
    return double.tryParse(value) ?? 0;
  }

  String _kcalLabel() {
    final suffix = _baseUnit == BaseUnitType.weight ? 'g' : 'ml';
    return 'kcal/100$suffix *';
  }

  String _kjLabel() {
    final suffix = _baseUnit == BaseUnitType.weight ? 'g' : 'ml';
    return 'kJ/100$suffix';
  }

  String _labelWithUnit(String title, String unit) {
    final suffix = _baseUnit == BaseUnitType.weight ? 'g' : 'ml';
    return '$title ($unit)/100$suffix';
  }

  bool get _canSubmit {
    final nameOk = _nameController.text.trim().isNotEmpty;
    final kcalText = _kcalController.text.trim();
    final kcalOk = double.tryParse(kcalText) != null && kcalText.isNotEmpty;
    return !_saving && nameOk && kcalOk;
  }
}
