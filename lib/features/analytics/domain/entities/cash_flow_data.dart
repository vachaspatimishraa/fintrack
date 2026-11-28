import 'package:fintrack/core/utils/collection_equality.dart';

class CashFlowPoint {
  final DateTime date;
  final double income;
  final double expense;
  final double netFlow;
  final double runningBalance;

  const CashFlowPoint({
    required this.date,
    required this.income,
    required this.expense,
    required this.netFlow,
    required this.runningBalance,
  });

  CashFlowPoint copyWith({
    DateTime? date,
    double? income,
    double? expense,
    double? netFlow,
    double? runningBalance,
  }) {
    return CashFlowPoint(
      date: date ?? this.date,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      netFlow: netFlow ?? this.netFlow,
      runningBalance: runningBalance ?? this.runningBalance,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CashFlowPoint &&
        other.date == date &&
        other.income == income &&
        other.expense == expense &&
        other.netFlow == netFlow &&
        other.runningBalance == runningBalance;
  }

  @override
  int get hashCode => Object.hash(date, income, expense, netFlow, runningBalance);
}

class CashFlowReport {
  final List<CashFlowPoint> points;
  final double netCashFlow;
  final double averageDailyFlow;
  final double highestIncome;
  final double highestExpense;

  const CashFlowReport({
    required this.points,
    required this.netCashFlow,
    required this.averageDailyFlow,
    required this.highestIncome,
    required this.highestExpense,
  });

  factory CashFlowReport.empty() {
    return const CashFlowReport(
      points: [],
      netCashFlow: 0.0,
      averageDailyFlow: 0.0,
      highestIncome: 0.0,
      highestExpense: 0.0,
    );
  }

  CashFlowReport copyWith({
    List<CashFlowPoint>? points,
    double? netCashFlow,
    double? averageDailyFlow,
    double? highestIncome,
    double? highestExpense,
  }) {
    return CashFlowReport(
      points: points ?? this.points,
      netCashFlow: netCashFlow ?? this.netCashFlow,
      averageDailyFlow: averageDailyFlow ?? this.averageDailyFlow,
      highestIncome: highestIncome ?? this.highestIncome,
      highestExpense: highestExpense ?? this.highestExpense,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CashFlowReport &&
        listEquals(other.points, points) &&
        other.netCashFlow == netCashFlow &&
        other.averageDailyFlow == averageDailyFlow &&
        other.highestIncome == highestIncome &&
        other.highestExpense == highestExpense;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(points),
        netCashFlow,
        averageDailyFlow,
        highestIncome,
        highestExpense,
      );
}
