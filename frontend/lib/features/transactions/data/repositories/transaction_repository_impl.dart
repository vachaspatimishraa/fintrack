import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/features/transactions/data/datasources/local/transaction_local_datasource.dart';
import 'package:fintrack/features/transactions/data/datasources/remote/transaction_remote_datasource.dart';
import 'package:fintrack/features/transactions/data/mappers/transaction_mapper.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_query_filter.dart';
import 'package:fintrack/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_event_bus.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/core/services/sync_service.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionLocalDatasource _localDatasource;
  final TransactionRemoteDataSource _remoteDatasource;
  final SyncService _syncService;
  final FinTrackApiClient? _apiClient;
  final Isar _isar;
  final TransactionEventBus _eventBus = TransactionEventBus();

  TransactionRepositoryImpl({
    required TransactionLocalDatasource localDatasource,
    required TransactionRemoteDataSource remoteDatasource,
    required SyncService syncService,
    FinTrackApiClient? apiClient,
    required Isar isar,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _syncService = syncService,
        _apiClient = apiClient,
        _isar = isar;

  // Reserved for sync engine usage
  TransactionRemoteDataSource get remoteDataSource => _remoteDatasource;

  String? get _currentUserId => _apiClient?.currentUser?.id;

  QueryBuilder<TransactionModel, TransactionModel, QAfterFilterCondition> _userFilter() {
    final userId = _currentUserId;
    if (userId != null) {
      return _isar.transactionModels.filter().userIdEqualTo(userId);
    }
    return _isar.transactionModels.filter().userIdIsNull();
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    return _localDatasource.watchTransactions(_currentUserId).map(
          (models) => models.map(TransactionMapper.toEntity).toList(),
        );
  }

  @override
  Stream<TransactionEntity?> watchTransaction(String uuid) {
    return _isar.transactionModels
        .filter()
        .uuidEqualTo(uuid)
        .watch(fireImmediately: true)
        .map((models) => models.isEmpty ? null : TransactionMapper.toEntity(models.first));
  }

  @override
  Stream<List<TransactionEntity>> watchRecentTransactions(int limit) {
    return _userFilter()
        .isDeletedEqualTo(false)
        .sortByDateDesc()
        .limit(limit)
        .watch(fireImmediately: true)
        .map((models) => models.map(TransactionMapper.toEntity).toList());
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsByCategory(String category) {
    return _userFilter()
        .categoryEqualTo(category)
        .isDeletedEqualTo(false)
        .watch(fireImmediately: true)
        .map((models) => models.map(TransactionMapper.toEntity).toList());
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsByDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _userFilter()
        .dateBetween(startOfDay, endOfDay)
        .isDeletedEqualTo(false)
        .watch(fireImmediately: true)
        .map((models) => models.map(TransactionMapper.toEntity).toList());
  }

  @override
  Stream<List<TransactionEntity>> watchDeletedTransactions() {
    return _userFilter()
        .isDeletedEqualTo(true)
        .watch(fireImmediately: true)
        .map((models) => models.map(TransactionMapper.toEntity).toList());
  }

  @override
  Stream<List<TransactionEntity>> watchPendingSyncTransactions() {
    return _userFilter()
        .isSyncedEqualTo(false)
        .watch(fireImmediately: true)
        .map((models) => models.map(TransactionMapper.toEntity).toList());
  }

  @override
  Future<List<TransactionEntity>> getTransactions() async {
    final models = await _localDatasource.getTransactions(_currentUserId);
    return models.map(TransactionMapper.toEntity).toList();
  }

  @override
  Future<TransactionEntity?> getTransactionByUuid(String uuid) async {
    final model = await _localDatasource.getTransactionByUuid(uuid);
    if (model == null) return null;
    return TransactionMapper.toEntity(model);
  }

  @override
  Future<void> saveTransaction(TransactionEntity transaction) async {
    final existingBefore = transaction.uuid.isEmpty
        ? null
        : await _localDatasource.getTransactionByUuid(transaction.uuid);
    final isNew = transaction.uuid.isEmpty || existingBefore == null;
    final userId = _currentUserId;

    final updatedTx = transaction.copyWith(
      uuid: transaction.uuid.isEmpty ? const Uuid().v4() : transaction.uuid,
      userId: userId,
      isSynced: false,
      createdAt: isNew ? DateTime.now() : existingBefore.createdAt,
      updatedAt: DateTime.now(),
    );

    final model = TransactionMapper.toModel(updatedTx);

    // Save to local database (Isar) atomically and update account balance once
    await _isar.writeTxn(() async {
      final existingInTxn =
          await _isar.transactionModels.filter().uuidEqualTo(model.uuid).findFirst();
      if (existingInTxn != null) {
        model.id = existingInTxn.id;
        final originalAccount = await _isar.accountModels
            .filter()
            .uuidEqualTo(existingInTxn.accountId)
            .findFirst();
        if (originalAccount != null) {
          if (existingInTxn.type == 'income') {
            originalAccount.balance -= existingInTxn.amount;
          } else {
            originalAccount.balance += existingInTxn.amount;
          }
          await _isar.accountModels.put(originalAccount);
        }
      }

      final account =
          await _isar.accountModels.filter().uuidEqualTo(model.accountId).findFirst();
      if (account != null) {
        if (model.type == 'income') {
          account.balance += model.amount;
        } else {
          account.balance -= model.amount;
        }
        await _isar.accountModels.put(account);
      }

      await _isar.transactionModels.put(model);
    });

    assert(model.accountId.isNotEmpty);
    // Enqueue sync jobs in sync queue
    final account =
        await _isar.accountModels.filter().uuidEqualTo(model.accountId).findFirst();
    if (account != null) {
      await _syncService.queueSync(
        entityType: 'account',
        entityUuid: account.uuid,
        action: 'update',
        payload: account.toJson(),
      );
    }

    await _syncService.queueSync(
      entityType: 'transaction',
      entityUuid: model.uuid,
      action: isNew ? 'create' : 'update',
      payload: model.toJson(),
    );

    _eventBus.publish(TransactionEvent(
      type: isNew ? TransactionEventType.transactionCreated : TransactionEventType.transactionUpdated,
      transactionUuid: model.uuid,
      payload: model.toJson(),
    ));
  }

  @override
  Future<void> deleteTransaction(String uuid) async {
    final transaction = await _isar.transactionModels.filter().uuidEqualTo(uuid).findFirst();
    if (transaction != null) {
      // Soft delete locally
      await _isar.writeTxn(() async {
        transaction.isDeleted = true;
        transaction.isSynced = false;
        transaction.updatedAt = DateTime.now();

        final account =
            await _isar.accountModels.filter().uuidEqualTo(transaction.accountId).findFirst();
        if (account != null) {
          if (transaction.type == 'income') {
            account.balance -= transaction.amount;
          } else {
            account.balance += transaction.amount;
          }
          await _isar.accountModels.put(account);
        }
        await _isar.transactionModels.put(transaction);
      });

      assert(transaction.accountId.isNotEmpty);
      final account =
          await _isar.accountModels.filter().uuidEqualTo(transaction.accountId).findFirst();
      if (account != null) {
        await _syncService.queueSync(
          entityType: 'account',
          entityUuid: account.uuid,
          action: 'update',
          payload: account.toJson(),
        );
      }

      await _syncService.queueSync(
        entityType: 'transaction',
        entityUuid: uuid,
        action: 'delete',
        payload: {},
      );

      _eventBus.publish(TransactionEvent(
        type: TransactionEventType.transactionDeleted,
        transactionUuid: uuid,
      ));
    }
  }

  @override
  Future<void> restoreTransaction(String uuid) async {
    final transaction = await _isar.transactionModels.filter().uuidEqualTo(uuid).findFirst();
    if (transaction != null) {
      await _isar.writeTxn(() async {
        transaction.isDeleted = false;
        transaction.isSynced = false;
        transaction.updatedAt = DateTime.now();

        final account =
            await _isar.accountModels.filter().uuidEqualTo(transaction.accountId).findFirst();
        if (account != null) {
          if (transaction.type == 'income') {
            account.balance += transaction.amount;
          } else {
            account.balance -= transaction.amount;
          }
          await _isar.accountModels.put(account);
        }
        await _isar.transactionModels.put(transaction);
      });

      assert(transaction.accountId.isNotEmpty);
      final account =
          await _isar.accountModels.filter().uuidEqualTo(transaction.accountId).findFirst();
      if (account != null) {
        await _syncService.queueSync(
          entityType: 'account',
          entityUuid: account.uuid,
          action: 'update',
          payload: account.toJson(),
        );
      }

      await _syncService.queueSync(
        entityType: 'transaction',
        entityUuid: uuid,
        action: 'update',
        payload: transaction.toJson(),
      );

      _eventBus.publish(TransactionEvent(
        type: TransactionEventType.transactionRestored,
        transactionUuid: uuid,
        payload: transaction.toJson(),
      ));
    }
  }

  @override
  Future<List<TransactionEntity>> getDeletedTransactions() async {
    final models = await _userFilter()
        .isDeletedEqualTo(true)
        .sortByDateDesc()
        .findAll();
    return models.map(TransactionMapper.toEntity).toList();
  }

  @override
  Future<List<TransactionEntity>> getTransactionsPaginated({
    required int limit,
    required int offset,
    required TransactionQueryFilter queryFilter,
  }) async {
    final models = await _localDatasource.getTransactionsPaginated(
      userId: _currentUserId,
      limit: limit,
      offset: offset,
      queryFilter: queryFilter,
    );
    return models.map(TransactionMapper.toEntity).toList();
  }
}
