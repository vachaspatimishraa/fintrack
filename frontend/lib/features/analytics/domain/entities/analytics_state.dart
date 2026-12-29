import 'package:fintrack/core/utils/collection_equality.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

class AnalyticsState {
  final double totalBalance;
  final double totalIncome;
  final double totalExpense;
  final double savings;
  final List<TransactionEntity> recentTransactions;

  const AnalyticsState({
    required this.totalBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.savings,
    required this.recentTransactions,
  });

  factory AnalyticsState.empty() {
    return const AnalyticsState(
      totalBalance: 0.0,
      totalIncome: 0.0,
      totalExpense: 0.0,
      savings: 0.0,
      recentTransactions: [],
    );
  }

  AnalyticsState copyWith({
    double? totalBalance,
    double? totalIncome,
    double? totalExpense,
    double? savings,
    List<TransactionEntity>? recentTransactions,
  }) {
    return AnalyticsState(
      totalBalance: totalBalance ?? this.totalBalance,
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      savings: savings ?? this.savings,
      recentTransactions: recentTransactions ?? this.recentTransactions,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AnalyticsState &&
        other.totalBalance == totalBalance &&
        other.totalIncome == totalIncome &&
        other.totalExpense == totalExpense &&
        other.savings == savings &&
        listEquals(other.recentTransactions, recentTransactions);
  }

  @override
  int get hashCode => Object.hash(
        totalBalance,
        totalIncome,
        totalExpense,
        savings,
        Object.hashAll(recentTransactions),
      );
}
