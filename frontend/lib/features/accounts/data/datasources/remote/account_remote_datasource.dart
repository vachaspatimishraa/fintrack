import 'package:flutter/foundation.dart';
import 'package:fintrack/core/network/api_client.dart';

class AccountRemoteDataSource {
  final FinTrackApiClient? _apiClient;

  AccountRemoteDataSource(this._apiClient);

  Future<List<Map<String, dynamic>>> fetchAccounts(String userId) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return [];
    try {
      final response = await client.getJson('/v1/data/accounts');
      return (response['items'] as List? ?? []).cast<Map<String, dynamic>>();
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote fetchAccounts error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> upsertAccount(Map<String, dynamic> jsonPayload) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      await client.putJson('/v1/data/accounts', body: jsonPayload);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote upsertAccount error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> deleteAccount(String uuid) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      await client.deleteJson('/v1/data/accounts/$uuid?soft=true');
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote deleteAccount error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }
}
