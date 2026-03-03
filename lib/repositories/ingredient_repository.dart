// Legacy compatibility shim.
//
// The app now stores ingredients using the data-layer repository located
// under `lib/data/repositories`. Some parts of the codebase (or IDE tooling)
// might still look up the old path, so we simply re-export the modern
// implementation from here to avoid analyzer errors.
export '../data/repositories/ingredient_repository.dart';
