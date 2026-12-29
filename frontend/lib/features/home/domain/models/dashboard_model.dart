import 'package:fintrack/core/utils/collection_equality.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

enum HomeSyncStatus {
  synced,
  syncing,
  offline,
  failed,
}

class DashboardModel {
  final AccountEntity? currentAccount;
  final double income;
  final double expense;
  final double balance;
  final int transactionCount;
  final List<TransactionEntity> recentTransactions;
  final HomeSyncStatus syncStatus;

  const DashboardModel({
    this.currentAccount,
    this.income = 0.0,
    this.expense = 0.0,
    this.balance = 0.0,
    this.transactionCount = 0,
    this.recentTransactions = const [],
    this.syncStatus = HomeSyncStatus.synced,
  });

  DashboardModel copyWith({
    AccountEntity? currentAccount,
    double? income,
    double? expense,
    double? balance,
    int? transactionCount,
    List<TransactionEntity>? recentTransactions,
    HomeSyncStatus? syncStatus,
    bool clearAccount = false,
  }) {
    return DashboardModel(
      currentAccount: clearAccount ? null : (currentAccount ?? this.currentAccount),
      income: income ?? this.income,
      expense: expense ?? this.expense,
      balance: balance ?? this.balance,
      transactionCount: transactionCount ?? this.transactionCount,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DashboardModel &&
        other.currentAccount == currentAccount &&
        other.income == income &&
        other.expense == expense &&
        other.balance == balance &&
        other.transactionCount == transactionCount &&
        listEquals(other.recentTransactions, recentTransactions) &&
        other.syncStatus == syncStatus;
  }

  @override
  int get hashCode => Object.hash(
        currentAccount,
        income,
        expense,
        balance,
        transactionCount,
        Object.hashAll(recentTransactions),
        syncStatus,
      );
}
