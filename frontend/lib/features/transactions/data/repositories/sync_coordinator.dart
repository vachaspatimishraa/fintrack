import 'dart:convert';
import 'package:isar/isar.dart';
import 'package:fintrack/core/database/isar/collections/sync_queue_item.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/features/transactions/data/datasources/remote/transaction_sync_adapter.dart';
import 'package:fintrack/features/transactions/domain/utils/conflict_resolver.dart';

class SyncCoordinator {
  final Isar _isar;
  final FinTrackApiClient _apiClient;
  final SyncService _syncService;

  SyncCoordinator({
    required Isar isar,
    required FinTrackApiClient apiClient,
    required SyncService syncService,
  })  : _isar = isar,
        _apiClient = apiClient,
        _syncService = syncService;

  Future<void> runSync() async {
    final queueItems = await _isar.syncQueueItems
        .filter()
        .syncStatusEqualTo('pending')
        .sortByCreatedAt()
        .findAll();

    for (final item in queueItems) {
      try {
        await _processQueueItem(item);
      } catch (_) {
        await _isar.writeTxn(() async {
          item.retryCount += 1;
          if (item.retryCount >= 5) {
            item.syncStatus = 'failed';
          }
          await _isar.syncQueueItems.put(item);
        });
      }
    }
  }

  Future<void> _processQueueItem(SyncQueueItem item) async {
    final payload = item.payload;
    if (item.entityType == 'transaction') {
      if (item.action == 'create' || item.action == 'update') {
        final payloadMap = jsonDecode(payload) as Map<String, dynamic>;
        final tx = TransactionSyncAdapter.fromSupabasePayload(payloadMap);

        final pullRes = await _apiClient.getJson('/v1/data/transactions');
        final items = (pullRes['items'] as List? ?? []).cast<Map<String, dynamic>>();
        final remoteRes = items.cast<Map<String, dynamic>?>().firstWhere(
              (r) => r?['id'] == tx.uuid,
              orElse: () => null,
            );

        if (remoteRes != null) {
          final remoteTx = TransactionSyncAdapter.fromSupabasePayload(remoteRes);
          final resolution = ConflictResolver.resolve(local: tx, remote: remoteTx);

          if (resolution == ConflictResolutionAction.downloadCloud) {
            final model = TransactionModel.fromJson(remoteRes);
            await _isar.writeTxn(() async {
              await _isar.transactionModels.put(model);
            });
            await _syncService.resolveQueueItem(item.id);
            return;
          }
        }

        await _apiClient.putJson('/v1/data/transactions', body: payloadMap);
      } else if (item.action == 'delete') {
        await _apiClient.deleteJson('/v1/data/transactions/${item.entityUuid}');
      }
    }

    await _syncService.resolveQueueItem(item.id);
  }

  Future<void> migrateGuestData(String newUserId) async {
    final localTransactions = await _isar.transactionModels
        .filter()
        .userIdEqualTo('guest')
        .findAll();

    await _isar.writeTxn(() async {
      for (final tx in localTransactions) {
        tx.userId = newUserId;
        tx.isSynced = false;
        await _isar.transactionModels.put(tx);
      }
    });

    for (final tx in localTransactions) {
      await _syncService.queueSync(
        entityType: 'transaction',
        entityUuid: tx.uuid,
        action: 'create',
        payload: tx.toJson(),
      );
    }

    await runSync();
  }
}
