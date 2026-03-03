// Legacy compatibility shim for the previous `DatabaseService`.
//
// The current codebase relies on `AppDatabase` and the `databaseProvider`
// defined under `lib/data/db`. This file re-exports those symbols so that
// older imports keep working without surfacing missing-library errors.
export '../data/db/app_database.dart' show AppDatabase, databaseProvider;
