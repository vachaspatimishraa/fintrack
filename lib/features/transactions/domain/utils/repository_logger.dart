import 'dart:developer' as developer;

class RepositoryLogger {
  static void logInfo(String message) {
    developer.log(message, name: 'RepositoryInfo');
  }

  static void logError(String message, [Object? error]) {
    developer.log('$message ${error != null ? "- $error" : ""}', name: 'RepositoryError');
  }

  static void logPerformance(String operation, int durationMs) {
    developer.log('$operation completed in ${durationMs}ms', name: 'RepositoryPerf');
  }

  static Map<String, dynamic> sanitizePayload(Map<String, dynamic> payload) {
    final Map<String, dynamic> sanitized = Map<String, dynamic>.from(payload);
    // Redact sensitive financial data from log statements
    if (sanitized.containsKey('amount')) sanitized['amount'] = '[REDACTED]';
    if (sanitized.containsKey('description')) sanitized['description'] = '[REDACTED]';
    if (sanitized.containsKey('title')) sanitized['title'] = '[REDACTED]';
    if (sanitized.containsKey('receipt_url')) sanitized['receipt_url'] = '[REDACTED]';
    if (sanitized.containsKey('receipt_local_path')) sanitized['receipt_local_path'] = '[REDACTED]';
    return sanitized;
  }
}
