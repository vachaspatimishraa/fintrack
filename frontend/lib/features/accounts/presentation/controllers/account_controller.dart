import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/home/providers/home_provider.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/providers/transaction_provider.dart';

class AccountController {
  final Ref _ref;

  AccountController(this._ref);

  Future<void> saveAccount({
    required AccountEntity account,
    required String name,
    required String type,
    required double balance,
    required String icon,
    required int colorValue,
    String? notes,
    String? openingBalanceTitle,
    String? openingBalanceDesc,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Account name cannot be empty.');
    }
    if (trimmedName.length > 40) {
      throw ArgumentError('Account name cannot exceed 40 characters.');
    }

    final repository = _ref.read(accountRepositoryProvider);
    final isNew = account.uuid.isEmpty;
    final accountUuid = isNew ? const Uuid().v4() : account.uuid;

    final updatedAccount = account.copyWith(
      uuid: accountUuid,
      name: trimmedName,
      type: type,
      balance: balance,
      icon: icon,
      colorValue: colorValue,
      notes: notes,
      clearNotes: notes == null,
    );

    await repository.saveAccount(updatedAccount);

    // If new account and balance > 0, create opening balance transaction
    if (isNew && balance > 0) {
      final transactionRepo = _ref.read(transactionRepositoryProvider);
      final openingTransaction = TransactionEntity(
        accountId: accountUuid,
        type: 'income',
        category: 'Opening Balance',
        categoryId: 'Opening Balance',
        amount: balance,
        title: openingBalanceTitle ?? 'Opening Balance',
        description: openingBalanceDesc ?? 'Initial balance for $trimmedName',
        date: DateTime.now(),
        isSystem: true,
      );
      await transactionRepo.saveTransaction(openingTransaction);
    }

    if (isNew) {
      // Set it as current account and last opened account
      await _ref.read(currentAccountProvider.notifier).selectAccount(accountUuid);
    }
  }

  Future<void> renameAccount(String uuid, String newName) async {
    final trimmedName = newName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Account name cannot be empty.');
    }
    if (trimmedName.length > 40) {
      throw ArgumentError('Account name cannot exceed 40 characters.');
    }

    final repository = _ref.read(accountRepositoryProvider);
    final account = await repository.getAccountByUuid(uuid);
    if (account != null) {
      await repository.saveAccount(account.copyWith(name: trimmedName));
    }
  }

  Future<void> deleteAccount(String uuid) async {
    final repository = _ref.read(accountRepositoryProvider);
    
    // Soft delete
    await repository.deleteAccount(uuid);

    // If deleted account was the current selected one, switch to another active one
    final currentUuid = _ref.read(currentAccountProvider);
    if (currentUuid == uuid) {
      final active = await repository.getAccounts();
      if (active.isNotEmpty) {
        await _ref.read(currentAccountProvider.notifier).selectAccount(active.first.uuid);
      } else {
        await _ref.read(currentAccountProvider.notifier).selectAccount(null);
      }
    }

    _ref.invalidate(accountsStreamProvider);
    _ref.invalidate(allAccountsStreamProvider);
    _ref.invalidate(everythingAccountsStreamProvider);
    _ref.invalidate(transactionsStreamProvider);
    _ref.invalidate(currentAccountModelProvider);
    _ref.invalidate(totalBalanceProvider);
    _ref.invalidate(homeStateProvider);
    await _ref.read(homeStateProvider.notifier).refreshDashboard();
  }

  Future<void> archiveAccount(String uuid, bool archive) async {
    final repository = _ref.read(accountRepositoryProvider);
    await repository.archiveAccount(uuid, archive);

    // If archiving the current selected account, switch to another active one
    if (archive) {
      final currentUuid = _ref.read(currentAccountProvider);
      if (currentUuid == uuid) {
        final active = await repository.getAccounts();
        if (active.isNotEmpty) {
          await _ref.read(currentAccountProvider.notifier).selectAccount(active.first.uuid);
        } else {
          await _ref.read(currentAccountProvider.notifier).selectAccount(null);
        }
      }
    }
  }

  Future<void> selectAccount(String uuid) async {
    await _ref.read(currentAccountProvider.notifier).selectAccount(uuid);
  }

  Future<void> restoreAccount(String uuid) async {
    final repository = _ref.read(accountRepositoryProvider);
    await repository.restoreAccount(uuid);
  }
}

final accountControllerProvider = Provider<AccountController>(AccountController.new);
