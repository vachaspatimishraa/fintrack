import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/data/mappers/transaction_mapper.dart';

class TransactionRemoteDataSource {
  final SupabaseClient? _supabase;

  TransactionRemoteDataSource(this._supabase);

  Future<void> upsertTransaction(TransactionEntity transaction) async {
    final supabase = _supabase;
    if (supabase == null) return;
    try {
      final payload = TransactionMapper.toJson(transaction);
      await supabase.from('transactions').upsert(payload);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote upsertTransaction error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> deleteTransaction(String uuid) async {
    final supabase = _supabase;
    if (supabase == null) return;
    try {
      await supabase.from('transactions').delete().eq('id', uuid);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote deleteTransaction error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<List<TransactionEntity>> fetchTransactions(String userId) async {
    final supabase = _supabase;
    if (supabase == null) return [];
    try {
      final response = await supabase
          .from('transactions')
          .select()
          .eq('user_id', userId);
      
      return (response as List? ?? [])
          .map((json) {
            try {
              return TransactionMapper.fromJson(json as Map<String, dynamic>);
            } catch (e, stack) {
              if (kDebugMode) {
                debugPrint('Remote transaction mapping error: $e');
                debugPrintStack(stackTrace: stack);
              }
              rethrow;
            }
          })
          .whereType<TransactionEntity>()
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
