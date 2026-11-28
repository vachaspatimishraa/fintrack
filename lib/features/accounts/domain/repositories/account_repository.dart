import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';

abstract class AccountRepository {
  Stream<List<AccountEntity>> watchAccounts();
  Stream<List<AccountEntity>> watchAllAccounts();
  Stream<List<AccountEntity>> watchEverything();
  Future<List<AccountEntity>> getAccounts();
  Future<List<AccountEntity>> getAllActiveAccounts();
  Future<List<AccountEntity>> getEverything();
  Future<AccountEntity?> getAccountByUuid(String uuid);
  Future<void> saveAccount(AccountEntity account);
  Future<void> deleteAccount(String uuid);
  Future<void> archiveAccount(String uuid, bool archive);
  Future<void> restoreAccount(String uuid);
  Future<void> syncAccounts();
}
