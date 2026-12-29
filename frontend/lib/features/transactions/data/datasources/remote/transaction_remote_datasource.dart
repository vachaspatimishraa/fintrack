import 'package:flutter/foundation.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/features/transactions/data/mappers/transaction_mapper.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

class TransactionRemoteDataSource {
  final FinTrackApiClient? _apiClient;

  TransactionRemoteDataSource(this._apiClient);

  Future<void> upsertTransaction(TransactionEntity transaction) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      final payload = TransactionMapper.toJson(transaction);
      await client.putJson('/v1/data/transactions', body: payload);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote upsertTransaction error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> deleteTransaction(String uuid) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      await client.deleteJson('/v1/data/transactions/$uuid');
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote deleteTransaction error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<List<TransactionEntity>> fetchTransactions(String userId) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return [];
    try {
      final response = await client.getJson('/v1/data/transactions');
      return (response['items'] as List? ?? [])
          .map((json) => TransactionMapper.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote fetchTransactions error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }
}
