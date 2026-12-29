import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/accounts/domain/repositories/account_repository.dart';
import 'package:fintrack/features/accounts/data/datasources/local/account_local_datasource.dart';
import 'package:fintrack/features/accounts/data/datasources/remote/account_remote_datasource.dart';
import 'package:fintrack/features/accounts/data/mappers/account_mapper.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/features/accounts/data/services/conflict_resolver.dart';

class AccountRepositoryImpl implements AccountRepository {
  final AccountLocalDatasource _localDatasource;
  final AccountRemoteDataSource _remoteDatasource;
  final SyncService _syncService;
  final FinTrackApiClient? _apiClient;
  final Isar? _isar;

  AccountRepositoryImpl({
    required AccountLocalDatasource localDatasource,
    required AccountRemoteDataSource remoteDatasource,
    required SyncService syncService,
    FinTrackApiClient? apiClient,
    Isar? isar,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _syncService = syncService,
        _apiClient = apiClient,
        _isar = isar;

  @override
  Stream<List<AccountEntity>> watchAccounts() {
    final userId = _apiClient?.currentUser?.id;
    return _localDatasource
        .watchAccounts(userId)
        .map((models) => models.map(AccountMapper.toEntity).toList());
  }

  @override
  Stream<List<AccountEntity>> watchAllAccounts() {
    final userId = _apiClient?.currentUser?.id;
    return _localDatasource
        .watchAllAccounts(userId)
        .map((models) => models.map(AccountMapper.toEntity).toList());
  }

  @override
  Stream<List<AccountEntity>> watchEverything() {
    final userId = _apiClient?.currentUser?.id;
    return _localDatasource
        .watchEverything(userId)
        .map((models) => models.map(AccountMapper.toEntity).toList());
  }

  @override
  Future<List<AccountEntity>> getAccounts() async {
    final userId = _apiClient?.currentUser?.id;
    final models = await _localDatasource.getAccounts(userId);
    return models.map(AccountMapper.toEntity).toList();
  }

  @override
  Future<List<AccountEntity>> getAllActiveAccounts() async {
    final userId = _apiClient?.currentUser?.id;
    final models = await _localDatasource.getAllActiveAccounts(userId);
    return models.map(AccountMapper.toEntity).toList();
  }

  @override
  Future<List<AccountEntity>> getEverything() async {
    final userId = _apiClient?.currentUser?.id;
    final models = await _localDatasource.getEverything(userId);
    return models.map(AccountMapper.toEntity).toList();
  }

  @override
  Future<AccountEntity?> getAccountByUuid(String uuid) async {
    final model = await _localDatasource.getAccountByUuid(uuid);
    return model != null ? AccountMapper.toEntity(model) : null;
  }

  @override
  Future<void> saveAccount(AccountEntity account) async {
    try {
      final existing = account.uuid.isEmpty
          ? null
          : await _localDatasource.getAccountByUuid(account.uuid);
      final isNew = account.uuid.isEmpty || existing == null;
      final accountUuid = account.uuid.isEmpty ? const Uuid().v4() : account.uuid;
      final now = DateTime.now();

      final model = AccountMapper.toModel(
        account.copyWith(
          uuid: accountUuid,
          createdAt: existing == null ? now : existing.createdAt,
          updatedAt: now,
          userId: _apiClient?.currentUser?.id,
          isSynced: false,
        ),
        existingId: existing?.id,
      );

      if (kDebugMode) {
        debugPrint('Saving account (UUID: ${model.uuid}, isNew: $isNew)');
      }

      await _localDatasource.putAccount(model);

      if (kDebugMode) {
        debugPrint('Local save successful. Queueing sync.');
      }

      // ignore: unawaited_futures
      _syncService.queueSync(
        entityType: 'account',
        entityUuid: model.uuid,
        action: isNew ? 'create' : 'update',
        payload: model.toJson(),
      ).catchError((e) {
        debugPrint('Sync queue failed for account: $e');
      });
    } catch (e, stackTrace) {
      debugPrint('ACCOUNT REPOSITORY SAVE FAILED');
      debugPrint(e.toString());
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  @override
  Future<void> deleteAccount(String uuid) async {
    final account = await _localDatasource.getAccountByUuid(uuid);
    if (account == null) return;

    final deletedTxUuids = <String>[];
    final isar = _isar;
    if (isar != null) {
      await isar.writeTxn(() async {
        final linkedTxs = await isar.transactionModels
            .filter()
            .accountIdEqualTo(uuid)
            .findAll();
        for (final tx in linkedTxs) {
          deletedTxUuids.add(tx.uuid);
        }
        await isar.transactionModels
            .filter()
            .accountIdEqualTo(uuid)
            .deleteAll();
        await isar.accountModels.delete(account.id);
      });
    } else {
      await _localDatasource.deleteAccount(account.id);
    }

    for (final txUuid in deletedTxUuids) {
      await _syncService.queueSync(
        entityType: 'transaction',
        entityUuid: txUuid,
        action: 'delete',
        payload: {'id': txUuid, 'account_id': uuid},
      );
    }

    await _syncService.queueSync(
      entityType: 'account',
      entityUuid: uuid,
      action: 'delete',
      payload: {'id': uuid},
    );
  }

  @override
  Future<void> archiveAccount(String uuid, bool archive) async {
    final account = await _localDatasource.getAccountByUuid(uuid);
    if (account != null) {
      account.isArchived = archive;
      account.updatedAt = DateTime.now();
      account.isSynced = false;

      await _localDatasource.putAccount(account);

      await _syncService.queueSync(
        entityType: 'account',
        entityUuid: uuid,
        action: 'update',
        payload: account.toJson(),
      );
    }
  }

  @override
  Future<void> restoreAccount(String uuid) async {
    final account = await _localDatasource.getAccountByUuid(uuid);
    if (account != null) {
      account.isDeleted = false;
      account.isArchived = false;
      account.updatedAt = DateTime.now();
      account.isSynced = false;

      await _localDatasource.putAccount(account);

      await _syncService.queueSync(
        entityType: 'account',
        entityUuid: uuid,
        action: 'update',
        payload: account.toJson(),
      );
    }
  }

  @override
  Future<void> syncAccounts() async {
    final userId = _apiClient?.currentUser?.id;
    if (userId == null) return;

    final remotePayloads = await _remoteDatasource.fetchAccounts(userId);
    for (final payload in remotePayloads) {
      final remoteAccount = AccountModel.fromJson(payload);
      final localAccount = await _localDatasource.getAccountByUuid(remoteAccount.uuid);

      if (localAccount == null) {
        if (!remoteAccount.isDeleted) {
          await _localDatasource.putAccount(remoteAccount);
        }
      } else {
        if (remoteAccount.isDeleted) {
          localAccount.isDeleted = true;
          localAccount.updatedAt = DateTime.now();
          await _localDatasource.putAccount(localAccount);
        } else {
          final resolution = ConflictResolver.resolve(local: localAccount, remote: remoteAccount);
          if (resolution == ConflictResolutionResult.remoteWins) {
            remoteAccount.id = localAccount.id;
            await _localDatasource.putAccount(remoteAccount);
          } else if (resolution == ConflictResolutionResult.localWins) {
            await _remoteDatasource.upsertAccount(localAccount.toJson());
          }
        }
      }
    }
  }
}
