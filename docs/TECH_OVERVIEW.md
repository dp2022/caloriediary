# Calorie Diary – Technical Overview

This document summarizes the architecture, components, and data flow of the Calorie Diary Flutter application. It is meant to give AI agents and new contributors a concise yet detailed understanding of the project so they can navigate the codebase confidently.

---

## 1. Goal of the Project

Calorie Diary helps users log eaten ingredients or meals, track macro/micro nutrients, and compare consumption against a configurable daily calorie limit. It prioritizes:

- Fast local storage using SQLite via the `sqlite3` FFI bindings.
- Ingredient-first workflows (barcode support, custom units, nutrient snapshots).
- Diary entries that remain accurate even if ingredient data changes later (values are stored as snapshots).
- Insightful summaries, statistics, and limit enforcement for today, tomorrow, and future days.

---

## 2. High-Level Architecture

```
┌────────────────────────────┐
│ Flutter UI (lib/views)     │  <- Widgets, navigation, input validation
└──────────────┬─────────────┘
               │ Riverpod providers expose async data/state
┌──────────────▼─────────────┐
│ Feature Providers (lib/    │
│ features/**/…_provider.dart│  <- orchestrate repositories/services
└──────────────┬─────────────┘
               │
┌──────────────▼─────────────┐
│ Services (lib/services)    │  <- aggregate operations (e.g., DiaryService)
└──────────────┬─────────────┘
               │
┌──────────────▼─────────────┐
│ Repositories (lib/data/…)  │  <- raw DB access & mapping entities↔models
└──────────────┬─────────────┘
               │
┌──────────────▼─────────────┐
│ SQLite database            │  <- migrations + FFI + sqlite3_flutter_libs
└────────────────────────────┘
```

Dependencies flow downward (UI → providers → services → repositories → DB). Data models (`lib/models`) remain pure Dart objects shared by all layers.

---

## 3. Project Structure Cheat Sheet

Top-level folders relevant to the app:

| Path | Purpose |
|------|---------|
| `lib/app.dart`, `lib/main.dart` | Bootstrap MaterialApp + ProviderScope |
| `lib/router/app_router.dart` | GoRouter configuration |
| `lib/views/` | UI screens (main shell, ingredient edit/pick, diary entry edit, etc.) |
| `lib/features/` | Feature-specific logic (daily summaries, entries, statistics, settings, ingredient search) |
| `lib/providers/` | General-purpose providers (repositories, services, ingredient library helpers) |
| `lib/services/` | High-level orchestration classes (`DiaryService`) |
| `lib/data/` | SQLite database, repositories, entities, migrations |
| `lib/models/` | Immutable domain models (Ingredient, Meal, DiaryEntry, Nutrients, DailyLimit) |
| `lib/utils/` | Common helpers (nutrient math, date formatting, logging) |
| `docs/` | Additional documentation (including this file) |

---

## 4. Core Screens & User Flows

### 4.1 `VMain` (lib/views/v_main.dart)
Acts as the root UI with a bottom navigation bar:

1. **Diary tab** – shows `_DailySummaryCard` with current day metrics and diary entries list. Users can:
   - Add new entries (`_openAddEntry` → `views/v_add_entry.dart`).
   - Edit amounts, change logged items, or delete entries (calls `DiaryService` via Riverpod providers).
   - Navigate between days or jump to today. State invalidations refresh both summary and entries.

2. **Statistics tab** – new `_StatisticsView` uses `fl_chart`:
   - Pie chart for today’s consumed vs remaining calories.
   - 30-day bar chart colored relative to each day’s limit.
   - Insight cards (average intake, on-target count, highest/lowest day).

3. **Library tab** – `_LibraryView` toggles between ingredient and meal browsers (list + search + edit).

4. **Settings tab** – `_SettingsView` lets users change daily calorie limit. Updates trigger re-computation of summaries for today/tomorrow + future days via provider invalidations.

---

## 5. Providers & State Management

The project uses **Riverpod 3**:

- `lib/providers/repositories.dart` exposes `FutureProvider`s for each repository (ingredient, meal, diary entries, daily limit). They depend on a shared SQLite database provider.
- `lib/providers/services.dart` builds higher-level services (currently `DiaryService`).
- Feature folders expose targeted providers:
  - `features/daily/daily_summary_provider.dart` for per-day summary data (totals + limit).
  - `features/entries/daily_entries_provider.dart` for diary entries by date.
  - `features/ingredients/ingredients_search_provider.dart` for search-as-you-type inside dialogs.
  - `features/settings/limit_provider.dart` for fetching/updating daily limits.
  - `features/statistics/statistics_provider.dart` for 30-day summaries powering charts.
- `lib/providers/ingredient_providers.dart` handles the ingredient browsing state (search query, filtering, and actions).

Provider invalidations are centralized when entries or limits change (see `_refreshCurrentDayData` in `v_main.dart`), ensuring all dependent widgets fetch fresh data.

---

## 6. Data & Persistence Layer

### 6.1 Database Configuration

- The SQLite database is initialized in `lib/data/db/app_database.dart`. It enforces foreign keys and runs structured migrations (`lib/data/db/migrations.dart`).
- `sqlite3_flutter_libs` bundles platform-specific native libraries: no platform channels or sqflite are used.

### 6.2 Repositories

- `lib/data/repositories/ingredient_repository.dart`
- `lib/data/repositories/meal_repository.dart`
- `lib/data/repositories/diary_entry_repository.dart`
- `lib/data/repositories/daily_limit_repository.dart`

Each repository:

1. Translates between domain models (`lib/models`) and database entities (`lib/data/entities`).
2. Executes SQL queries using sqlite3’s typed bindings.
3. Ensures referential integrity (e.g., deleting ingredient units when removing an ingredient).

Repositories favor synchronous APIs (sqlite3 FFI is synchronous). Access is wrapped by async providers to avoid blocking the UI while running compute-heavy operations.

### 6.3 Diary Entries & Snapshot Logic

- When logging consumption (`DiaryService.logIngredient/logMeal`), the service captures a **snapshot** of nutrients (`NutrientCalculator`) and stores it directly in `diary_entries`.
- Each entry also stores `day_limit_kcal_snapshot` so historical entries stay linked to the limit at that time, even if the global limit changes later.
- Updating an entry recalculates nutrients based on the new amount or target ingredient/meal.

---

## 7. Models & Calculations

- `Ingredient` supports custom `IngredientUnit`s (mass, volume, count). Units convert to grams/milliliters when possible.
- `NutrientCalculator` provides scaling helpers (per ingredient amount, per meal composition).
- `Meal` contains `MealItem`s referencing ingredient IDs and units. Snapshots for meals aggregate their ingredients’ nutrients.
- `DailySummary` aggregates totals for a date and stores the applicable calorie limit.

---

## 8. Key Dependencies

| Package | Purpose |
|---------|---------|
| `flutter_riverpod` | State management, providers |
| `go_router` | Declarative navigation |
| `sqlite3` + `sqlite3_flutter_libs` | Native SQLite via Dart FFI |
| `path_provider` | Locating app document directory for DB |
| `fl_chart` | Statistics tab charts (pie/bar) |
| `mobile_scanner` | Barcode scanning (ingredient EAN search) |
| `flutter_slidable` | Swipe actions in lists |

---

## 9. Typical Data Flow Example (Diary Entry)

1. User taps FAB on diary tab → `VMain._openAddEntry()` pushes `v_add_entry`.
2. Entry screen uses `diaryServiceProvider` and ingredient/meal search providers to build the form.
3. After submission, `DiaryService` gathers ingredient data, calculates nutrients via `NutrientCalculator`, resolves daily limit snapshot, and calls `DiaryEntryRepository.logIngredient`.
4. Upon success, UI invalidates `dailySummaryProvider` and `dailyEntriesProvider` for the active date plus `monthlyCalorieStatsProvider` to refresh charts.
5. Updated widgets rebuild automatically with `AsyncValue.when`.

---

## 10. Development Tips

- **Analyzer & formatting**: Use `flutter analyze` and `dart format lib test`.
- **DB schema changes**: Update migrations and entities simultaneously; run on a fresh database or add a new migration step.
- **Provider invalidation**: Whenever mutating data (add/update/delete entry, change limit, edit ingredient/meal), ensure related providers are invalidated so UI stays consistent.
- **Testing**: `test/` contains unit tests for nutrient calculations. Add more for repositories/services as needed.

---

## 11. Useful Entry Points

- UI: `lib/views/v_main.dart`
- Providers: `lib/providers/repositories.dart`, `lib/features/**`
- Services: `lib/services/diary_service.dart`
- Database: `lib/data/db/app_database.dart`
- Migrations: `lib/data/db/migrations.dart`
- Entities: `lib/data/entities/*`
- Models: `lib/models/*`

---

This overview should act as the backbone for AI tools (and humans) to reason about the project. When adding new features, consider following the same layer boundaries (UI → provider → service → repository → DB) and keep providers/invalidations in sync to avoid stale UI. Happy hacking!
