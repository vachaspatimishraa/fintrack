import 'dart:io';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/features/transactions/domain/entities/failure_model.dart';

class FailureMapper {
  static Failure fromException(Object exception) {
    if (exception is BackendAuthException) {
      return Failure(
        code: 'AUTH_ERROR',
        message: exception.message,
        action: 'Please sign in again.',
      );
    } else if (exception is ApiException) {
      return Failure(
        code: 'DATABASE_ERROR',
        message: exception.message,
        action: 'Backend sync failure. Retrying in background.',
        isRetryAvailable: true,
      );
    } else if (exception is SocketException) {
      return const Failure(
        code: 'NETWORK_ERROR',
        message: 'No internet connection available.',
        action: 'Saved locally. Will sync automatically.',
        isRetryAvailable: true,
      );
    }
    return Failure(
      code: 'UNKNOWN_ERROR',
      message: exception.toString(),
      action: 'An unexpected error occurred.',
    );
  }
}
