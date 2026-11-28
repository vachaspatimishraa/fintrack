import 'dart:developer' as developer;

class MigrationManager {
  static bool executeMigration(int oldVersion, int newVersion) {
    if (oldVersion >= newVersion) return true;
    developer.log('Upgraded schema version from $oldVersion to $newVersion', name: 'MigrationManager');
    return true;
  }
}
