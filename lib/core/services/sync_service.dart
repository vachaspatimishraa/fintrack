import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:isar/isar.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/core/database/isar/collections/category_model.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/core/database/isar/collections/budget_model.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/core/database/isar/collections/sync_queue_item.dart';
import 'package:fintrack/core/config/supabase_config_service.dart';
import 'package:fintrack/core/network/connectivity_service.dart';
import 'package:fintrack/core/utils/sync_preferences.dart';

class SyncService {
  final Isar _isar;
  final ConnectivityService _connectivity;
  final SupabaseClient? _supabase;

  final _pendingCountController = StreamController<int>.broadcast();
  final _syncStatusController = StreamController<bool>.broadcast();

  bool _isSyncing = false;
  bool _syncPendingFollowUp = false;
  StreamSubscription? _connectivitySubscription;

  SyncService({
    required Isar isar,
    required ConnectivityService connectivity,
    SupabaseClient? supabase,
  })  : _isar = isar,
        _connectivity = connectivity,
        _supabase = supabase {
    _init();
  }

  SupabaseClient? get _client => _supabase ?? SupabaseConfigService.clientOrNull;

  Stream<int> get onPendingCountChanged => _pendingCountController.stream;
  Stream<bool> get onSyncStatusChanged => _syncStatusController.stream;

  void _init() {
    // Automatically trigger sync when connectivity is restored
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((connected) {
      if (connected) {
        triggerSync();
      }
    });

    // Send initial pending count
    _updatePendingCount();
  }

  Future<void> _updatePendingCount() async {
    final count = await _isar.syncQueueItems.count();
    _pendingCountController.add(count);
  }

  Future<void> queueSync({
    required String entityType,
    required String entityUuid,
    required String action,
    required Map<String, dynamic> payload,
  }) async {
    final item = SyncQueueItem()
      ..entityType = entityType
      ..entityUuid = entityUuid
      ..action = action
      ..payload = jsonEncode(payload)
      ..createdAt = DateTime.now()
      ..retryCount = 0
      ..syncStatus = 'pending';

    await _isar.writeTxn(() async {
      await _isar.syncQueueItems.put(item);
    });

    await _updatePendingCount();
    triggerSync();
  }

  Future<void> resolveQueueItem(Id id) async {
    await _isar.writeTxn(() async {
      await _isar.syncQueueItems.delete(id);
    });
    await _updatePendingCount();
  }

  Future<void> triggerSync() async {
    if (_isSyncing) {
      _syncPendingFollowUp = true;
      return;
    }

    final hasInternet = await _connectivity.checkConnection();
    if (!hasInternet) return;

    final supabase = _client;
    if (supabase == null) return;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return; // Guest mode - no sync to cloud

    _isSyncing = true;
    _syncStatusController.add(true);

    try {
      await _enqueueUnsyncedLocalData(userId);

      // 1. Push local mutations and claimed guest data (parents before children)
      await _processSyncQueue(userId);

      // 2. Pull remote updates and cloud backups into local Isar
      await _pullFromCloud(userId);

      // Save last sync time upon successful completion without exceptions
      await SyncPreferences.saveLastSync();
    } catch (e) {
      debugPrint('Sync execution error: $e');
    } finally {
      _isSyncing = false;
      final shouldFollowUp = _syncPendingFollowUp;
      _syncPendingFollowUp = false;
      _syncStatusController.add(false);
      await _updatePendingCount();
      if (shouldFollowUp) {
        unawaited(triggerSync());
      }
    }
  }

  /// Claims any local/guest records for [userId] without network I/O so the app
  /// can open immediately with local + claimed data while background sync runs.
  Future<void> claimGuestDataForUser(String userId) async {
    if (userId.isEmpty) return;

    await _isar.writeTxn(() async {
      final guestAccounts =
          await _isar.accountModels.filter().userIdIsNull().findAll();
      for (final account in guestAccounts) {
        account.userId = userId;
        account.isSynced = false;
        await _isar.accountModels.put(account);
      }

      final guestTransactions =
          await _isar.transactionModels.filter().userIdIsNull().findAll();
      for (final tx in guestTransactions) {
        tx.userId = userId;
        tx.isSynced = false;
        await _isar.transactionModels.put(tx);
      }

      final guestBudgets =
          await _isar.budgetModels.filter().ownerIdEqualTo('').findAll();
      for (final budget in guestBudgets) {
        budget.ownerId = userId;
        budget.syncStatus = 'pending';
        await _isar.budgetModels.put(budget);
      }

      final guestGoals =
          await _isar.goalModels.filter().ownerIdEqualTo('').findAll();
      for (final goal in guestGoals) {
        goal.ownerId = userId;
        goal.syncStatus = 'pending';
        await _isar.goalModels.put(goal);
      }

      final guestCategories = await _isar.categoryModels
          .filter()
          .isDefaultEqualTo(false)
          .and()
          .group((q) => q.userIdEqualTo('guest').or().userIdEqualTo(''))
          .findAll();
      for (final category in guestCategories) {
        category.userId = userId;
        category.isSynced = false;
        await _isar.categoryModels.put(category);
      }
    });
  }

  /// Converts all records owned by [previousUserId] back into local guest
  /// records on sign-out so all financial data remains preserved locally.
  Future<void> detachUserDataToLocal(String previousUserId) async {
    if (previousUserId.isEmpty) return;

    await _isar.writeTxn(() async {
      final userAccounts = await _isar.accountModels
          .filter()
          .userIdEqualTo(previousUserId)
          .findAll();
      for (final account in userAccounts) {
        account.userId = null;
        account.isSynced = false;
        await _isar.accountModels.put(account);
      }

      final userTransactions = await _isar.transactionModels
          .filter()
          .userIdEqualTo(previousUserId)
          .findAll();
      for (final tx in userTransactions) {
        tx.userId = null;
        tx.isSynced = false;
        await _isar.transactionModels.put(tx);
      }

      final userBudgets = await _isar.budgetModels
          .filter()
          .ownerIdEqualTo(previousUserId)
          .findAll();
      for (final budget in userBudgets) {
        budget.ownerId = '';
        budget.syncStatus = 'pending';
        await _isar.budgetModels.put(budget);
      }

      final userGoals = await _isar.goalModels
          .filter()
          .ownerIdEqualTo(previousUserId)
          .findAll();
      for (final goal in userGoals) {
        goal.ownerId = '';
        goal.syncStatus = 'pending';
        await _isar.goalModels.put(goal);
      }

      final userCategories = await _isar.categoryModels
          .filter()
          .userIdEqualTo(previousUserId)
          .and()
          .isDefaultEqualTo(false)
          .findAll();
      for (final category in userCategories) {
        category.userId = 'guest';
        category.isSynced = false;
        await _isar.categoryModels.put(category);
      }

      // Clear stale pending queue items so account switches don't replay
      // prior user's queued deletes on the wrong session.
      await _isar.syncQueueItems.clear();
    });

    await _updatePendingCount();
  }

  /// Ensures all local unsynced entities for [userId] (e.g. claimed guest data)
  /// are queued for cloud backup before [_processSyncQueue] runs.
  Future<void> _enqueueUnsyncedLocalData(String userId) async {
    final existingQueue = await _isar.syncQueueItems.where().findAll();
    final queuedKeys = <String>{
      for (final item in existingQueue) '${item.entityType}:${item.entityUuid}',
    };

    final newItems = <SyncQueueItem>[];

    void addIfMissing({
      required String entityType,
      required String uuid,
      required bool isDeleted,
      required Map<String, dynamic> payload,
    }) {
      if (uuid.isEmpty) return;
      final key = '$entityType:$uuid';
      if (queuedKeys.contains(key)) return;
      queuedKeys.add(key);
      newItems.add(
        SyncQueueItem()
          ..entityType = entityType
          ..entityUuid = uuid
          ..action = isDeleted ? 'delete' : 'create'
          ..payload = jsonEncode(payload)
          ..createdAt = DateTime.now()
          ..retryCount = 0
          ..syncStatus = 'pending',
      );
    }

    final unsyncedAccounts = await _isar.accountModels
        .filter()
        .userIdEqualTo(userId)
        .and()
        .isSyncedEqualTo(false)
        .findAll();
    for (final a in unsyncedAccounts) {
      addIfMissing(
        entityType: 'account',
        uuid: a.uuid,
        isDeleted: a.isDeleted,
        payload: a.toJson(),
      );
    }

    final unsyncedCategories = await _isar.categoryModels
        .filter()
        .userIdEqualTo(userId)
        .and()
        .isDefaultEqualTo(false)
        .and()
        .isSyncedEqualTo(false)
        .findAll();
    for (final c in unsyncedCategories) {
      addIfMissing(
        entityType: 'category',
        uuid: c.uuid,
        isDeleted: c.isDeleted,
        payload: c.toJson(),
      );
    }

    final unsyncedBudgets = await _isar.budgetModels
        .filter()
        .ownerIdEqualTo(userId)
        .and()
        .not()
        .syncStatusEqualTo('synced')
        .findAll();
    for (final b in unsyncedBudgets) {
      addIfMissing(
        entityType: 'budget',
        uuid: b.uuid,
        isDeleted: b.isDeleted,
        payload: b.toJson(),
      );
    }

    final unsyncedGoals = await _isar.goalModels
        .filter()
        .ownerIdEqualTo(userId)
        .and()
        .not()
        .syncStatusEqualTo('synced')
        .findAll();
    for (final g in unsyncedGoals) {
      addIfMissing(
        entityType: 'goal',
        uuid: g.uuid,
        isDeleted: g.isDeleted,
        payload: g.toJson(),
      );
    }

    final unsyncedTransactions = await _isar.transactionModels
        .filter()
        .userIdEqualTo(userId)
        .and()
        .isSyncedEqualTo(false)
        .findAll();
    for (final t in unsyncedTransactions) {
      addIfMissing(
        entityType: 'transaction',
        uuid: t.uuid,
        isDeleted: t.isDeleted,
        payload: t.toJson(),
      );
    }

    if (newItems.isNotEmpty) {
      await _isar.writeTxn(() async {
        await _isar.syncQueueItems.putAll(newItems);
      });
      await _updatePendingCount();
    }
  }

  @visibleForTesting
  static int entityPriority(String entityType) {
    return switch (entityType) {
      'account' => 0,
      'category' => 1,
      'budget' => 2,
      'goal' => 3,
      'transaction' => 4,
      _ => 5,
    };
  }

  Future<void> _processSyncQueue(String userId) async {
    final queueItems = await _isar.syncQueueItems
        .where()
        .filter()
        .not()
        .syncStatusEqualTo('processing')
        .sortByCreatedAt()
        .findAll();

    // Sync parent entities (accounts, categories) before dependent records
    // (budgets, goals, transactions) to satisfy cloud foreign key constraints.
    queueItems.sort((a, b) {
      final pA = entityPriority(a.entityType);
      final pB = entityPriority(b.entityType);
      if (pA != pB) return pA.compareTo(pB);
      return a.createdAt.compareTo(b.createdAt);
    });

    for (final item in queueItems) {
      if (item.retryCount >= 5) {
        await _isar.writeTxn(() async {
          item.syncStatus = 'failed';
          await _isar.syncQueueItems.put(item);
        });
        continue;
      }

      await _isar.writeTxn(() async {
        item.syncStatus = 'processing';
        await _isar.syncQueueItems.put(item);
      });

      final success = await _processQueueItem(item, userId);

      await _isar.writeTxn(() async {
        if (success) {
          await _isar.syncQueueItems.delete(item.id);
        } else {
          item.retryCount += 1;
          item.syncStatus = 'pending';
          await _isar.syncQueueItems.put(item);
        }
      });
    }
  }

  Future<bool> _processQueueItem(SyncQueueItem item, String userId) async {
    final supabase = _client;
    if (supabase == null) return false;
    try {
      final payload = jsonDecode(item.payload) as Map<String, dynamic>;
      payload['user_id'] = userId;

      String table;
      switch (item.entityType) {
        case 'account':
          table = 'accounts';
          break;
        case 'transaction':
          table = 'transactions';
          break;
        case 'budget':
          table = 'budgets';
          break;
        case 'goal':
          table = 'goals';
          break;
        case 'category':
          table = 'categories';
          break;
        default:
          table = '${item.entityType}s';
      }

      if (table == 'transactions' && item.action != 'delete') {
        // Verify required keys are present and non-null
        if (payload['id'] == null) throw Exception('Transaction payload missing required field: id');
        if (payload['user_id'] == null) throw Exception('Transaction payload missing required field: user_id');
        if (payload['account_id'] == null) throw Exception('Transaction payload missing required field: account_id');
        if (payload['amount'] == null) throw Exception('Transaction payload missing required field: amount');
        if (payload['transaction_date'] == null) throw Exception('Transaction payload missing required field: transaction_date');
        if (payload['transaction_time'] == null) throw Exception('Transaction payload missing required field: transaction_time');

        // Verify keys match Supabase exactly (No extra keys, no missing keys)
        final requiredKeys = {
          'id',
          'user_id',
          'account_id',
          'type',
          'category_id',
          'category',
          'amount',
          'title',
          'description',
          'currency',
          'payment_method',
          'receipt_url',
          'transaction_date',
          'transaction_time',
          'created_at',
          'updated_at',
          'is_deleted',
          'is_synced',
          'is_recurring',
          'is_system',
          'sync_version',
        };

        for (final k in requiredKeys) {
          if (!payload.containsKey(k)) {
            throw Exception('Transaction payload missing key: $k');
          }
        }

        final extraKeys = payload.keys.where((k) => !requiredKeys.contains(k)).toList();
        if (extraKeys.isNotEmpty) {
          throw Exception('Transaction payload has additional keys not matching Supabase schema: $extraKeys');
        }
      }

      if (kDebugMode) {
        debugPrint('Syncing ${item.action} on $table (${item.entityUuid})');
      }

      if (item.action == 'delete') {
        try {
          await supabase.from(table).delete().eq('id', item.entityUuid);
        } catch (_) {
          await supabase.from(table).update({
            'is_deleted': true,
            'updated_at': DateTime.now().toIso8601String(),
          }).eq('id', item.entityUuid);
        }
      } else {
        await supabase.from(table).upsert(payload);
      }

      // Mark locally as synced
      await _markAsSyncedLocally(item.entityType, item.entityUuid, userId);

      return true;
    } catch (e) {
      final errorStr = e.toString();
      if (kDebugMode) {
        debugPrint('Sync error for item ${item.id} (${item.entityType}): $errorStr');
      }

      // Verify RLS: if Supabase returns permission denied or RLS violation, stop retrying
      if (errorStr.contains('permission denied') || errorStr.contains('new row violates row level security')) {
        if (kDebugMode) {
          debugPrint('CRITICAL: RLS Permission Denied. Skipping retry.');
        }
        return true; // Mark as processed/resolved to remove from queue
      }

      return false;
    }
  }

  Future<void> _markAsSyncedLocally(String entityType, String uuid, String userId) async {
    await _isar.writeTxn(() async {
      if (entityType == 'account') {
        final local = await _isar.accountModels.filter().uuidEqualTo(uuid).findFirst();
        if (local != null) {
          local.isSynced = true;
          local.userId = userId;
          await _isar.accountModels.put(local);
        }
      } else if (entityType == 'transaction') {
        final local = await _isar.transactionModels.filter().uuidEqualTo(uuid).findFirst();
        if (local != null) {
          local.isSynced = true;
          local.userId = userId;
          await _isar.transactionModels.put(local);
        }
      } else if (entityType == 'budget') {
        final local = await _isar.budgetModels.filter().uuidEqualTo(uuid).findFirst();
        if (local != null) {
          local.syncStatus = 'synced';
          local.ownerId = userId;
          await _isar.budgetModels.put(local);
        }
      } else if (entityType == 'goal') {
        final local = await _isar.goalModels.filter().uuidEqualTo(uuid).findFirst();
        if (local != null) {
          local.syncStatus = 'synced';
          local.ownerId = userId;
          await _isar.goalModels.put(local);
        }
      } else if (entityType == 'category') {
        final local = await _isar.categoryModels.filter().uuidEqualTo(uuid).findFirst();
        if (local != null) {
          local.isSynced = true;
          local.userId = userId;
          await _isar.categoryModels.put(local);
        }
      }
    });
  }

  Future<void> _pullFromCloud(String userId) async {
    final supabase = _client;
    if (supabase == null) return;
    // 1. Pull Accounts
    try {
      final accountsData = await supabase.from('accounts').select().eq('user_id', userId);
      final remoteUuids = <String>{};
      for (final item in accountsData) {
        try {
          final remoteAccount = AccountModel.fromJson(item)
            ..userId = userId
            ..isSynced = true;
          remoteUuids.add(remoteAccount.uuid);
          final localAccount = await _isar.accountModels.filter().uuidEqualTo(remoteAccount.uuid).findFirst();

          if (localAccount == null) {
            if (!remoteAccount.isDeleted) {
              await _isar.writeTxn(() async {
                await _isar.accountModels.put(remoteAccount);
              });
            }
          } else {
            if (remoteAccount.isDeleted) {
              await _isar.writeTxn(() async {
                localAccount.isDeleted = true;
                localAccount.isSynced = true;
                localAccount.updatedAt = DateTime.now();
                await _isar.accountModels.put(localAccount);
              });
            } else if (remoteAccount.updatedAt.isAfter(localAccount.updatedAt) ||
                localAccount.userId != userId) {
              if (kDebugMode) {
                debugPrint('Conflict resolved (Account): Remote wins for ${remoteAccount.uuid}');
              }
              await _isar.writeTxn(() async {
                remoteAccount.id = localAccount.id;
                await _isar.accountModels.put(remoteAccount);
              });
            }
          }
        } catch (itemErr) {
          if (kDebugMode) {
            debugPrint('Error parsing account item: $itemErr');
          }
        }
      }

      // Reconcile local active accounts missing from cloud (hard-deleted on cloud)
      final localSyncedAccounts = await _isar.accountModels
          .filter()
          .userIdEqualTo(userId)
          .isDeletedEqualTo(false)
          .isSyncedEqualTo(true)
          .findAll();
      for (final local in localSyncedAccounts) {
        if (!remoteUuids.contains(local.uuid)) {
          await _isar.writeTxn(() async {
            local.isDeleted = true;
            local.updatedAt = DateTime.now();
            await _isar.accountModels.put(local);
          });
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Cloud pull synchronization error for Accounts: $e');
      }
    }

    // 2. Pull Transactions
    try {
      final transactionsData = await supabase.from('transactions').select().eq('user_id', userId);
      final remoteUuids = <String>{};
      for (final item in transactionsData) {
        try {
          final remoteTx = TransactionModel.fromJson(item)
            ..userId = userId
            ..isSynced = true;
          remoteUuids.add(remoteTx.uuid);
          final localTx = await _isar.transactionModels.filter().uuidEqualTo(remoteTx.uuid).findFirst();

          if (localTx == null) {
            if (!remoteTx.isDeleted) {
              await _isar.writeTxn(() async {
                await _isar.transactionModels.put(remoteTx);
              });
            }
          } else {
            if (remoteTx.isDeleted) {
              await _isar.writeTxn(() async {
                localTx.isDeleted = true;
                localTx.isSynced = true;
                localTx.updatedAt = DateTime.now();
                await _isar.transactionModels.put(localTx);
              });
            } else if (remoteTx.updatedAt.isAfter(localTx.updatedAt) ||
                localTx.userId != userId) {
              debugPrint('Conflict resolved (Transaction): Remote wins for transaction ${remoteTx.uuid}');
              await _isar.writeTxn(() async {
                remoteTx.id = localTx.id;
                await _isar.transactionModels.put(remoteTx);
              });
            }
          }
        } catch (itemErr) {
          debugPrint('Error parsing transaction item: $itemErr');
        }
      }

      // Reconcile local active transactions missing from cloud (hard-deleted on cloud)
      final localSyncedTxs = await _isar.transactionModels
          .filter()
          .userIdEqualTo(userId)
          .isDeletedEqualTo(false)
          .isSyncedEqualTo(true)
          .findAll();
      for (final local in localSyncedTxs) {
        if (!remoteUuids.contains(local.uuid)) {
          await _isar.writeTxn(() async {
            local.isDeleted = true;
            local.updatedAt = DateTime.now();
            await _isar.transactionModels.put(local);
          });
        }
      }
    } catch (e) {
      debugPrint('Cloud pull synchronization error for Transactions: $e');
    }

    // 3. Pull Budgets
    try {
      final budgetsData = await supabase.from('budgets').select().eq('user_id', userId);
      final remoteUuids = <String>{};
      for (final item in budgetsData) {
        try {
          final remoteBudget = BudgetModel.fromJson(item)
            ..ownerId = userId
            ..syncStatus = 'synced';
          remoteUuids.add(remoteBudget.uuid);
          final localBudget = await _isar.budgetModels.filter().uuidEqualTo(remoteBudget.uuid).findFirst();

          if (localBudget == null) {
            if (!remoteBudget.isDeleted) {
              await _isar.writeTxn(() async {
                await _isar.budgetModels.put(remoteBudget);
              });
            }
          } else {
            if (remoteBudget.isDeleted) {
              await _isar.writeTxn(() async {
                localBudget.isDeleted = true;
                localBudget.syncStatus = 'synced';
                localBudget.updatedAt = DateTime.now();
                await _isar.budgetModels.put(localBudget);
              });
            } else if (remoteBudget.updatedAt.isAfter(localBudget.updatedAt) ||
                localBudget.ownerId != userId) {
              await _isar.writeTxn(() async {
                remoteBudget.id = localBudget.id;
                await _isar.budgetModels.put(remoteBudget);
              });
            }
          }
        } catch (itemErr) {
          debugPrint('Error parsing budget item: $itemErr');
        }
      }

      // Reconcile local active budgets missing from cloud
      final localSyncedBudgets = await _isar.budgetModels
          .filter()
          .ownerIdEqualTo(userId)
          .isDeletedEqualTo(false)
          .syncStatusEqualTo('synced')
          .findAll();
      for (final local in localSyncedBudgets) {
        if (!remoteUuids.contains(local.uuid)) {
          await _isar.writeTxn(() async {
            local.isDeleted = true;
            local.updatedAt = DateTime.now();
            await _isar.budgetModels.put(local);
          });
        }
      }
    } catch (e) {
      debugPrint('Cloud pull synchronization error for Budgets: $e');
    }

    // 4. Pull Goals
    try {
      final goalsData = await supabase.from('goals').select().eq('user_id', userId);
      final remoteUuids = <String>{};
      for (final item in goalsData) {
        try {
          final remoteGoal = GoalModel.fromJson(item)
            ..ownerId = userId
            ..syncStatus = 'synced';
          remoteUuids.add(remoteGoal.uuid);
          final localGoal = await _isar.goalModels.filter().uuidEqualTo(remoteGoal.uuid).findFirst();

          if (localGoal == null) {
            if (!remoteGoal.isDeleted) {
              await _isar.writeTxn(() async {
                await _isar.goalModels.put(remoteGoal);
              });
            }
          } else {
            if (remoteGoal.isDeleted) {
              await _isar.writeTxn(() async {
                localGoal.isDeleted = true;
                localGoal.syncStatus = 'synced';
                localGoal.updatedAt = DateTime.now();
                await _isar.goalModels.put(localGoal);
              });
            } else if (remoteGoal.updatedAt.isAfter(localGoal.updatedAt) ||
                localGoal.ownerId != userId) {
              await _isar.writeTxn(() async {
                remoteGoal.id = localGoal.id;
                await _isar.goalModels.put(remoteGoal);
              });
            }
          }
        } catch (itemErr) {
          debugPrint('Error parsing goal item: $itemErr');
        }
      }

      // Reconcile local active goals missing from cloud
      final localSyncedGoals = await _isar.goalModels
          .filter()
          .ownerIdEqualTo(userId)
          .isDeletedEqualTo(false)
          .syncStatusEqualTo('synced')
          .findAll();
      for (final local in localSyncedGoals) {
        if (!remoteUuids.contains(local.uuid)) {
          await _isar.writeTxn(() async {
            local.isDeleted = true;
            local.updatedAt = DateTime.now();
            await _isar.goalModels.put(local);
          });
        }
      }
    } catch (e) {
      debugPrint('Cloud pull synchronization error for Goals: $e');
    }
  }

  Future<bool> hasGuestData() async {
    final accountCount = await _isar.accountModels.filter().userIdIsNull().count();
    final txCount = await _isar.transactionModels.filter().userIdIsNull().count();
    final budgetCount = await _isar.budgetModels.filter().ownerIdEqualTo('').count();
    final goalCount = await _isar.goalModels.filter().ownerIdEqualTo('').count();
    return accountCount > 0 || txCount > 0 || budgetCount > 0 || goalCount > 0;
  }

  Future<void> migrateGuestData() async {
    final userId = _client?.auth.currentUser?.id;
    if (userId == null) return;

    await claimGuestDataForUser(userId);
    await triggerSync();
  }

  /// Permanently removes all financial records from local storage and, when
  /// signed in, deletes the user's cloud backup records from Supabase.
  Future<void> deleteAllUserData({String? userId}) async {
    final activeUserId = userId ?? _client?.auth.currentUser?.id;
    final supabase = _client;

    if (activeUserId != null && supabase != null) {
      // Delete child records first to respect cloud foreign keys.
      const tables = [
        'transactions',
        'budgets',
        'goals',
        'categories',
        'accounts',
      ];
      for (final table in tables) {
        try {
          await supabase.from(table).delete().eq('user_id', activeUserId);
        } catch (e) {
          debugPrint('Cloud data delete error on $table: $e');
        }
      }
    }

    await _isar.writeTxn(() async {
      await _isar.transactionModels.clear();
      await _isar.budgetModels.clear();
      await _isar.goalModels.clear();
      await _isar.accountModels.clear();
      await _isar.categoryModels.filter().isDefaultEqualTo(false).deleteAll();
      await _isar.syncQueueItems.clear();
    });

    await _updatePendingCount();
  }

  void dispose() {
    _connectivitySubscription?.cancel();
    _pendingCountController.close();
    _syncStatusController.close();
  }
}
