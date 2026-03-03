# Calorie Diary

Calorie Diary is a Flutter app for tracking daily calorie intake with a local SQLite database. It supports managing ingredients and meals (with multiple units), logging what you eat, showing daily totals vs. limits, barcode scanning on mobile, and per-day calorie limits.

## Features
- Daily diary: summary of calories and macros, entries list with edit/delete gating to today/yesterday, jump-to-today shortcut.
- Ingredients & meals library: CRUD, favorites prioritized, search by name/EAN, desktop hides camera buttons.
- Units and macros: base 100g/100ml, extra units per ingredient/meal, snapshot of macros at log time.
- Daily limits: default limit stored in DB, per-day overrides, historical limits preserved.
- Barcode scanning: mobile-only scanner to fill EAN/search (uses `mobile_scanner`).
- Cross-platform targets: Android/iOS primary, Linux/Windows/macOS desktop builds for dev/testing.

## Project Structure
- `lib/main.dart`: app bootstrap with Riverpod + GoRouter.
- `lib/views/`: screens (`v_main.dart`, `v_add_entry.dart`, `v_edit_ingredient.dart`, `v_edit_meal.dart`, pickers, scanner).
- `lib/models/`: domain models (ingredients, meals, diary entries, limits).
- `lib/data/`: DB layer, migrations, repositories, entities.
- `lib/features/`: providers for daily summary, entries, search, settings (limits).
- `lib/utils/`: helpers (nutrient calculator, debug logging).
- `docs/database_schema.md`: schema and migration notes.

## Setup
1) Install Flutter 3.24+ with Dart 3.10+.
2) Run `flutter pub get`.
3) For Android/iOS, ensure camera permissions are set up (barcode scanning).

## Running
- Mobile/web/desktop: `flutter run -d <device_id>` (e.g., `-d android`, `-d chrome`, `-d linux`).
- Tests: `flutter test`.
- Analyze/format: `flutter analyze`, `dart format lib test`.

## Database & Migrations
- SQLite via `sqlite3`/`sqlite3_flutter_libs`, versioned migrations in `lib/data/db/migrations.dart`.
- Default daily limit (200 kcal) seeded on migration v2.
- Path logged in debug builds (`logDebug` in `app_database.dart`).

## Notes
- Editing diary entries and adding entries is limited to today and yesterday; older dates are locked.
- Camera/scanner buttons are hidden on Linux/Windows/WEB.
- Barcode scanning works only on mobile; desktop uses manual EAN entry/search.
