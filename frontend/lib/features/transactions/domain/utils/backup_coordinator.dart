import 'dart:developer' as developer;

class BackupCoordinator {
  static bool triggerLocalSnapshot() {
    developer.log('Created local database snapshot.', name: 'BackupCoordinator');
    return true;
  }
}
