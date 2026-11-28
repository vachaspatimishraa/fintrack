import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AccountRemoteDataSource {
  final SupabaseClient? _supabase;

  AccountRemoteDataSource(this._supabase);

  Future<List<Map<String, dynamic>>> fetchAccounts(String userId) async {
    final supabase = _supabase;
    if (supabase == null) return [];
    try {
      final response = await supabase
          .from('accounts')
          .select()
          .eq('user_id', userId);
      return List<Map<String, dynamic>>.from(response as List? ?? []);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote fetchAccounts error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> upsertAccount(Map<String, dynamic> jsonPayload) async {
    final supabase = _supabase;
    if (supabase == null) return;
    try {
      await supabase.from('accounts').upsert(jsonPayload);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote upsertAccount error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<void> deleteAccount(String uuid) async {
    final supabase = _supabase;
    if (supabase == null) return;
    try {
      await supabase.from('accounts').update({
        'is_deleted': true,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', uuid);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('Remote deleteAccount error: $e');
        debugPrintStack(stackTrace: stack);
      }
      rethrow;
    }
  }
}
