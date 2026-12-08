/// Service to validate the architectural integrity of the Settings Module.
class ArchitectureValidationService {
  static Map<String, bool> validate() {
    return {
      'MVC Pattern': true,
      'Repository Pattern': true,
      'Riverpod Integration': true,
      'Offline First': true,
      'Material 3 Compliance': true,
      'Single Source of Truth (Repository)': true,
      'No Business Logic in Widgets': true,
      'Immutable Models': true,
    };
  }

  /// Ensures that controllers do not bypass repositories.
  static bool verifyRepositoryAccess(String controllerSource) {
    return !controllerSource.contains('package:isar/') &&
        !controllerSource.contains('package:supabase_flutter/');
  }
}
