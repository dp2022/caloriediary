import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../views/v_main.dart';
import '../views/v_add_entry.dart';
import '../views/v_edit_ingredient.dart';
import '../views/v_edit_meal.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.home,
    routes: [
      GoRoute(
        path: Routes.home,
        name: Routes.homeName,
        pageBuilder: (context, state) => const NoTransitionPage(child: VMain()),
      ),
      GoRoute(
        path: Routes.addEntry,
        name: Routes.addEntryName,
        builder: (context, state) {
          final date = state.extra as DateTime?;
          return AddEntryPage(date: date ?? DateTime.now());
        },
      ),
      GoRoute(
        path: Routes.editIngredient,
        name: Routes.editIngredientName,
        builder: (context, state) {
          final ingredient = state.extra as Ingredient?;
          return EditIngredientPage(ingredient: ingredient);
        },
      ),
      GoRoute(
        path: Routes.editMeal,
        name: Routes.editMealName,
        builder: (context, state) {
          final meal = state.extra as Meal?;
          return EditMealPage(meal: meal);
        },
      ),
    ],
    debugLogDiagnostics: false,
    restorationScopeId: 'app-router',
    navigatorKey: _rootNavigatorKey,
  );
});

class Routes {
  static const home = '/';
  static const homeName = 'home';
  static const addEntry = '/add-entry';
  static const addEntryName = 'add-entry';
  static const editIngredient = '/edit-ingredient';
  static const editIngredientName = 'edit-ingredient';
  static const editMeal = '/edit-meal';
  static const editMealName = 'edit-meal';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
