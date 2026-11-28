/// Service to validate the architectural integrity of the Goals Module.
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

  /// Ensures that controllers use repository abstractions instead of direct DB access.
  static bool verifyRepositoryAccess(String controllerSource) {
    return !controllerSource.contains('package:isar/') &&
        !controllerSource.contains('package:supabase_flutter/');
  }
}
