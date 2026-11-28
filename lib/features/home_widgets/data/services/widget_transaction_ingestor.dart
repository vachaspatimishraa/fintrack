import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/features/accounts/domain/repositories/account_repository.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_snapshot_service.dart';
import 'package:fintrack/features/home_widgets/domain/entities/pending_widget_transaction.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/domain/repositories/transaction_repository.dart';

/// Reads transactions queued natively by Android `WidgetQuickAddActivity` and commits
/// them offline-first into Isar via [TransactionRepository], updating wallet snapshots.
class WidgetTransactionIngestor {
  static const String pendingQueueKey = 'pending_widget_transactions';

  static Future<void>? _activeFlush;

  final SharedPreferences _prefs;
  final TransactionRepository _transactionRepository;
  final AccountRepository _accountRepository;
  final WidgetSnapshotService _snapshotService;

  WidgetTransactionIngestor({
    required SharedPreferences prefs,
    required TransactionRepository transactionRepository,
    required AccountRepository accountRepository,
    required WidgetSnapshotService snapshotService,
  })  : _prefs = prefs,
        _transactionRepository = transactionRepository,
        _accountRepository = accountRepository,
        _snapshotService = snapshotService;

  /// Drains pending widget transactions idempotently and returns saved count.
  Future<int> flushPending({bool reloadPrefs = true}) async {
    if (_activeFlush != null) {
      await _activeFlush;
    }

    int ingestedCount = 0;
    final currentRun = () async {
      if (reloadPrefs) {
        await _prefs.reload();
      }
      final rawJson = _prefs.getString(pendingQueueKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        return;
      }

      List<dynamic> decoded;
      try {
        final dynamic parsed = jsonDecode(rawJson);
        if (parsed is! List) {
          await _prefs.setString(pendingQueueKey, '[]');
          return;
        }
        decoded = parsed;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Widget queue JSON decode error: $e');
        }
        await _prefs.setString(pendingQueueKey, '[]');
        return;
      }

      final remaining = <Map<String, dynamic>>[];

      for (final rawItem in decoded) {
        if (rawItem is! Map) continue;
        final item = PendingWidgetTransaction.fromJson(
          Map<String, dynamic>.from(rawItem),
        );
        if (!item.isValid) continue;

        try {
          final existing = await _transactionRepository.getTransactionByUuid(
            item.pendingId,
          );
          if (existing != null) {
            continue;
          }

          final txDate = item.createdAtMillis > 0
              ? DateTime.fromMillisecondsSinceEpoch(item.createdAtMillis)
              : DateTime.now();

          final entity = TransactionEntity(
            uuid: item.pendingId,
            accountId: item.accountId,
            type: item.type,
            categoryId: item.category,
            category: item.category,
            amount: item.amount,
            title: item.title.trim(),
            description: '',
            paymentMethod: 'cash',
            date: txDate,
            createdAt: txDate,
            updatedAt: txDate,
          );

          await _transactionRepository.saveTransaction(entity);
          ingestedCount++;
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Widget transaction save deferred (${item.pendingId}): $e');
          }
          remaining.add(item.toJson());
        }
      }

      await _prefs.setString(pendingQueueKey, jsonEncode(remaining));

      if (ingestedCount > 0) {
        final accounts = await _accountRepository.getAccounts();
        await _snapshotService.writeWalletsSnapshot(accounts);
      }
    }();

    _activeFlush = currentRun;
    try {
      await currentRun;
    } finally {
      _activeFlush = null;
    }

    return ingestedCount;
  }
}
