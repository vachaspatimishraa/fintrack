import 'dart:developer' as developer;

class AnalyticsReporter {
  static void reportPerformance(String operation, int durationMs) {
    developer.log('$operation took ${durationMs}ms', name: 'AnalyticsPerf');
  }

  static void reportError(String errorCode, String errorMessage) {
    developer.log('Code: $errorCode | Msg: $errorMessage', name: 'AnalyticsError');
  }

  static void reportSyncQueueSize(int size) {
    developer.log('Pending upload queue size is $size', name: 'AnalyticsSync');
  }
}
