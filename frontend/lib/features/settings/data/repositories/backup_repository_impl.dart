import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/core/database/isar/collections/backup_history_model.dart';
import 'package:fintrack/core/database/isar/collections/budget_model.dart';
import 'package:fintrack/core/database/isar/collections/category_model.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/settings/data/mappers/backup_history_mapper.dart';
import 'package:fintrack/features/settings/domain/entities/backup_history_entity.dart';
import 'package:fintrack/features/settings/domain/repositories/backup_repository.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';

class BackupRepositoryImpl implements BackupRepository {
  final Isar _isar;
  final Ref _ref;
  final Directory Function()? _backupDirectoryBuilder;

  BackupRepositoryImpl(
    this._isar,
    this._ref, {
    Directory Function()? backupDirectoryBuilder,
  }) : _backupDirectoryBuilder = backupDirectoryBuilder;

  Future<Directory> _getBackupDir() async {
    final baseDir = _backupDirectoryBuilder != null
        ? _backupDirectoryBuilder()
        : await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(baseDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  Future<File> _backupFileFor(String uuid) async {
    final dir = await _getBackupDir();
    return File(p.join(dir.path, '$uuid.json'));
  }

  @override
  Future<void> createManualBackup() async {
    final now = DateTime.now();
    final backupUuid = const Uuid().v4();

    final accounts = await _isar.accountModels.where().findAll();
    final transactions = await _isar.transactionModels.where().findAll();
    final budgets = await _isar.budgetModels.where().findAll();
    final goals = await _isar.goalModels.where().findAll();
    final categories = await _isar.categoryModels
        .filter()
        .isDefaultEqualTo(false)
        .findAll();

    final payload = {
      'version': 1,
      'created_at': now.toIso8601String(),
      'accounts': accounts.map((e) => e.toJson()).toList(),
      'transactions': transactions.map((e) => e.toJson()).toList(),
      'budgets': budgets.map((e) => e.toJson()).toList(),
      'goals': goals.map((e) => e.toJson()).toList(),
      'categories': categories.map((e) => e.toJson()).toList(),
    };

    final encoded = jsonEncode(payload);
    final bytes = utf8.encode(encoded);
    final checksum = sha256.convert(bytes).toString();
    final file = await _backupFileFor(backupUuid);
    await file.writeAsBytes(bytes, flush: true);

    final recordCount = accounts.length +
        transactions.length +
        budgets.length +
        goals.length +
        categories.length;

    final backup = BackupHistoryModel()
      ..uuid = backupUuid
      ..backupName =
          'Backup ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}'
      ..backupType = 'manual'
      ..createdAt = now
      ..fileSize = bytes.length
      ..recordCount = recordCount
      ..status = 'success'
      ..checksum = checksum
      ..version = 1;

    await _isar.writeTxn(() => _isar.backupHistoryModels.put(backup));
  }

  @override
  Future<void> restoreFromBackup(String uuid) async {
    final file = await _backupFileFor(uuid);
    if (!await file.exists()) {
      throw StateError('Backup file for $uuid could not be found.');
    }

    final decoded =
        jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final activeUserId = _ref.read(authProvider).user?.id;

    final accountsJson =
        (decoded['accounts'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final transactionsJson =
        (decoded['transactions'] as List?)?.cast<Map<String, dynamic>>() ??
            const [];
    final budgetsJson =
        (decoded['budgets'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final goalsJson =
        (decoded['goals'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final categoriesJson =
        (decoded['categories'] as List?)?.cast<Map<String, dynamic>>() ??
            const [];

    await _isar.writeTxn(() async {
      for (final raw in accountsJson) {
        final model = AccountModel.fromJson(raw)
          ..userId = activeUserId
          ..isSynced = false;
        if (model.uuid.isEmpty) continue;
        final existing = await _isar.accountModels
            .filter()
            .uuidEqualTo(model.uuid)
            .findFirst();
        if (existing != null) model.id = existing.id;
        await _isar.accountModels.put(model);
      }

      for (final raw in categoriesJson) {
        final model = CategoryModel.fromJson(raw);
        if (model.uuid.isEmpty) continue;
        if (!model.isDefault) {
          model
            ..userId = activeUserId ?? 'guest'
            ..isSynced = false;
        }
        final existing = await _isar.categoryModels
            .filter()
            .uuidEqualTo(model.uuid)
            .findFirst();
        if (existing != null) model.id = existing.id;
        await _isar.categoryModels.put(model);
      }

      for (final raw in budgetsJson) {
        final model = BudgetModel.fromJson(raw)
          ..ownerId = activeUserId ?? ''
          ..syncStatus = 'pending';
        if (model.uuid.isEmpty) continue;
        final existing = await _isar.budgetModels
            .filter()
            .uuidEqualTo(model.uuid)
            .findFirst();
        if (existing != null) model.id = existing.id;
        await _isar.budgetModels.put(model);
      }

      for (final raw in goalsJson) {
        final model = GoalModel.fromJson(raw)
          ..ownerId = activeUserId ?? ''
          ..syncStatus = 'pending';
        if (model.uuid.isEmpty) continue;
        final existing = await _isar.goalModels
            .filter()
            .uuidEqualTo(model.uuid)
            .findFirst();
        if (existing != null) model.id = existing.id;
        await _isar.goalModels.put(model);
      }

      for (final raw in transactionsJson) {
        final model = TransactionModel.fromJson(raw)
          ..userId = activeUserId
          ..isSynced = false;
        if (model.uuid.isEmpty) continue;
        final existing = await _isar.transactionModels
            .filter()
            .uuidEqualTo(model.uuid)
            .findFirst();
        if (existing != null) model.id = existing.id;
        await _isar.transactionModels.put(model);
      }
    });
  }

  @override
  Future<List<BackupHistoryEntity>> getBackupHistory() async {
    final models =
        await _isar.backupHistoryModels.where().sortByCreatedAtDesc().findAll();
    return models.map(BackupHistoryMapper.toEntity).toList();
  }

  @override
  Stream<List<BackupHistoryEntity>> watchBackupHistory() {
    return _isar.backupHistoryModels
        .where()
        .sortByCreatedAtDesc()
        .watch(fireImmediately: true)
        .map((models) => models.map(BackupHistoryMapper.toEntity).toList());
  }

  @override
  Future<void> deleteBackup(String uuid) async {
    final file = await _backupFileFor(uuid);
    if (await file.exists()) {
      await file.delete();
    }
    await _isar.writeTxn(() async {
      await _isar.backupHistoryModels.filter().uuidEqualTo(uuid).deleteFirst();
    });
  }

  @override
  Future<void> verifyBackup(String uuid) async {
    final record = await _isar.backupHistoryModels
        .filter()
        .uuidEqualTo(uuid)
        .findFirst();
    if (record == null) {
      throw StateError('Backup record $uuid does not exist.');
    }

    final file = await _backupFileFor(uuid);
    if (!await file.exists()) {
      await _isar.writeTxn(() async {
        record.status = 'failed';
        await _isar.backupHistoryModels.put(record);
      });
      throw StateError('Backup file missing for $uuid.');
    }

    final bytes = await file.readAsBytes();
    final actualChecksum = sha256.convert(bytes).toString();
    final isValid = record.checksum.isEmpty || record.checksum == actualChecksum;

    await _isar.writeTxn(() async {
      record.status = isValid ? 'success' : 'failed';
      await _isar.backupHistoryModels.put(record);
    });

    if (!isValid) {
      throw StateError('Backup checksum verification failed for $uuid.');
    }
  }

  @override
  Future<void> triggerCloudSync() async {
    await _ref.read(syncStatusProvider.notifier).triggerSync();
  }
}
