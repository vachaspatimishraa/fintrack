import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fintrack/features/budget/domain/entities/budget_entity.dart';
import 'package:fintrack/features/budget/domain/entities/budget_api_contract.dart';
import 'package:fintrack/features/budget/data/mappers/budget_mapper.dart';

/// Contract-compliant remote datasource for Budget synchronization.
class BudgetRemoteDataSource {
  final SupabaseClient? _supabase;

  BudgetRemoteDataSource(this._supabase);

  /// Uploads (upserts) a budget to Supabase.
  Future<void> upload(BudgetEntity budget) async {
    final supabase = _supabase;
    if (supabase == null) return;
    try {
      final payload = BudgetMapper.toJson(budget);
      await supabase.from(BudgetApiContract.tableBudgets).upsert(payload);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget upload error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  /// Downloads all budgets for a user from Supabase.
  Future<List<BudgetEntity>> download(String userId) async {
    final supabase = _supabase;
    if (supabase == null) return [];
    try {
      final response = await supabase
          .from(BudgetApiContract.tableBudgets)
          .select()
          .eq(BudgetApiContract.fOwnerId, userId);
      
      return (response as List? ?? [])
          .map((json) {
            try {
              return BudgetMapper.fromJson(json as Map<String, dynamic>);
            } catch (e, stack) {
              if (kDebugMode) {
                debugPrint('Remote budget mapping error: $e');
                debugPrintStack(stackTrace: stack);
              }
              rethrow;
            }
          })
          .whereType<BudgetEntity>()
          .toList();
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget download error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  /// Marks a budget as deleted on the remote server.
  Future<void> softDelete(String uuid) async {
    final supabase = _supabase;
    if (supabase == null) return;
    try {
      await supabase.from(BudgetApiContract.tableBudgets).update({
        'is_deleted': true,
        'deleted_at': DateTime.now().toIso8601String(),
      }).eq(BudgetApiContract.fId, uuid);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget softDelete error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  /// Restores a deleted budget on the remote server.
  Future<void> restore(String uuid) async {
    final supabase = _supabase;
    if (supabase == null) return;
    try {
      await supabase.from(BudgetApiContract.tableBudgets).update({
        'is_deleted': false,
        'deleted_at': null,
      }).eq(BudgetApiContract.fId, uuid);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote budget restore error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }
}
