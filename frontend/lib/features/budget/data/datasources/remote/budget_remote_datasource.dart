import 'package:flutter/foundation.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/features/budget/data/mappers/budget_mapper.dart';
import 'package:fintrack/features/budget/domain/entities/budget_api_contract.dart';
import 'package:fintrack/features/budget/domain/entities/budget_entity.dart';

class BudgetRemoteDataSource {
  final FinTrackApiClient? _apiClient;

  BudgetRemoteDataSource(this._apiClient);

  Future<void> upload(BudgetEntity budget) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      final payload = BudgetMapper.toJson(budget);
      await client.putJson('/v1/data/${BudgetApiContract.tableBudgets}', body: payload);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget upload error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<List<BudgetEntity>> download(String userId) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return [];
    try {
      final response = await client.getJson('/v1/data/${BudgetApiContract.tableBudgets}');
      return (response['items'] as List? ?? [])
          .map((json) => BudgetMapper.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget download error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> softDelete(String uuid) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      await client.deleteJson('/v1/data/${BudgetApiContract.tableBudgets}/$uuid?soft=true');
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget softDelete error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> restore(String uuid) async {
    final client = _apiClient;
    if (client == null || !client.isConfigured || client.currentUser == null) return;
    try {
      await client.putJson(
        '/v1/data/${BudgetApiContract.tableBudgets}',
        body: {
          'id': uuid,
          'is_deleted': false,
          'deleted_at': null,
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget restore error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }
}
