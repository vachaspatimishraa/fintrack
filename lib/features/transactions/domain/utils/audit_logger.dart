import 'dart:developer' as developer;

class AuditLogger {
  static void logEvent(String eventType, String entityUuid, {String userId = 'guest'}) {
    developer.log(
      'User: $userId | Action: $eventType | Entity: $entityUuid | Timestamp: ${DateTime.now().toIso8601String()}',
      name: 'AuditLogger',
    );
  }
}
