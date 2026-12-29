import 'package:fintrack/core/utils/collection_equality.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

class CustomReportFilter {
  final DateTime? startDate;
  final DateTime? endDate;
  final List<String> selectedAccounts;
  final List<String> selectedCategories;
  final List<String> selectedTypes; // income, expense, transfer, adjustment, refund
  final double? minAmount;
  final double? maxAmount;
  final String searchQuery;
  final String? paymentMethod;

  const CustomReportFilter({
    this.startDate,
    this.endDate,
    this.selectedAccounts = const [],
    this.selectedCategories = const [],
    this.selectedTypes = const [],
    this.minAmount,
    this.maxAmount,
    this.searchQuery = '',
    this.paymentMethod,
  });

  factory CustomReportFilter.empty() => const CustomReportFilter();

  CustomReportFilter copyWith({
    DateTime? startDate,
    DateTime? endDate,
    List<String>? selectedAccounts,
    List<String>? selectedCategories,
    List<String>? selectedTypes,
    double? minAmount,
    double? maxAmount,
    String? searchQuery,
    String? paymentMethod,
  }) {
    return CustomReportFilter(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      selectedAccounts: selectedAccounts ?? this.selectedAccounts,
      selectedCategories: selectedCategories ?? this.selectedCategories,
      selectedTypes: selectedTypes ?? this.selectedTypes,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      searchQuery: searchQuery ?? this.searchQuery,
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomReportFilter &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        listEquals(other.selectedAccounts, selectedAccounts) &&
        listEquals(other.selectedCategories, selectedCategories) &&
        listEquals(other.selectedTypes, selectedTypes) &&
        other.minAmount == minAmount &&
        other.maxAmount == maxAmount &&
        other.searchQuery == searchQuery &&
        other.paymentMethod == paymentMethod;
  }

  @override
  int get hashCode => Object.hash(
        startDate,
        endDate,
        Object.hashAll(selectedAccounts),
        Object.hashAll(selectedCategories),
        Object.hashAll(selectedTypes),
        minAmount,
        maxAmount,
        searchQuery,
        paymentMethod,
      );
}

class CustomReportConfig {
  final String uuid;
  final String name;
  final CustomReportFilter filter;
  final String groupBy; // day, week, month, quarter, year, category, account, budget
  final String sortBy; // newest, oldest, highestAmount, lowestAmount, category, account
  final String chartType; // line, bar, pie, area, progress
  final DateTime createdAt;

  const CustomReportConfig({
    required this.uuid,
    required this.name,
    required this.filter,
    required this.groupBy,
    required this.sortBy,
    required this.chartType,
    required this.createdAt,
  });

  CustomReportConfig copyWith({
    String? uuid,
    String? name,
    CustomReportFilter? filter,
    String? groupBy,
    String? sortBy,
    String? chartType,
    DateTime? createdAt,
  }) {
    return CustomReportConfig(
      uuid: uuid ?? this.uuid,
      name: name ?? this.name,
      filter: filter ?? this.filter,
      groupBy: groupBy ?? this.groupBy,
      sortBy: sortBy ?? this.sortBy,
      chartType: chartType ?? this.chartType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomReportConfig &&
        other.uuid == uuid &&
        other.name == name &&
        other.filter == filter &&
        other.groupBy == groupBy &&
        other.sortBy == sortBy &&
        other.chartType == chartType &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(uuid, name, filter, groupBy, sortBy, chartType, createdAt);
}

class CustomReportStats {
  final double income;
  final double expense;
  final double savings;
  final double cashFlow;
  final double averageTransaction;
  final double largestTransaction;
  final int transactionCount;
  final double budgetUtilization;
  final double complianceScore;

  const CustomReportStats({
    required this.income,
    required this.expense,
    required this.savings,
    required this.cashFlow,
    required this.averageTransaction,
    required this.largestTransaction,
    required this.transactionCount,
    required this.budgetUtilization,
    required this.complianceScore,
  });

  factory CustomReportStats.zero() => const CustomReportStats(
        income: 0.0,
        expense: 0.0,
        savings: 0.0,
        cashFlow: 0.0,
        averageTransaction: 0.0,
        largestTransaction: 0.0,
        transactionCount: 0,
        budgetUtilization: 0.0,
        complianceScore: 100.0,
      );

  CustomReportStats copyWith({
    double? income,
    double? expense,
    double? savings,
    double? cashFlow,
    double? averageTransaction,
    double? largestTransaction,
    int? transactionCount,
    double? budgetUtilization,
    double? complianceScore,
  }) {
    return CustomReportStats(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      cashFlow: cashFlow ?? this.cashFlow,
      averageTransaction: averageTransaction ?? this.averageTransaction,
      largestTransaction: largestTransaction ?? this.largestTransaction,
      transactionCount: transactionCount ?? this.transactionCount,
      budgetUtilization: budgetUtilization ?? this.budgetUtilization,
      complianceScore: complianceScore ?? this.complianceScore,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomReportStats &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.cashFlow == cashFlow &&
        other.averageTransaction == averageTransaction &&
        other.largestTransaction == largestTransaction &&
        other.transactionCount == transactionCount &&
        other.budgetUtilization == budgetUtilization &&
        other.complianceScore == complianceScore;
  }

  @override
  int get hashCode => Object.hash(
        income,
        expense,
        savings,
        cashFlow,
        averageTransaction,
        largestTransaction,
        transactionCount,
        budgetUtilization,
        complianceScore,
      );
}

class CustomReportGroup {
  final String name;
  final double income;
  final double expense;
  final double savings;
  final int transactionCount;

  const CustomReportGroup({
    required this.name,
    required this.income,
    required this.expense,
    required this.savings,
    required this.transactionCount,
  });

  CustomReportGroup copyWith({
    String? name,
    double? income,
    double? expense,
    double? savings,
    int? transactionCount,
  }) {
    return CustomReportGroup(
      name: name ?? this.name,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      transactionCount: transactionCount ?? this.transactionCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomReportGroup &&
        other.name == name &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.transactionCount == transactionCount;
  }

  @override
  int get hashCode => Object.hash(name, income, expense, savings, transactionCount);
}

class CustomReportDataset {
  final CustomReportFilter filter;
  final CustomReportStats stats;
  final List<TransactionEntity> transactions;
  final List<CustomReportGroup> groups;
  final bool isEmpty;

  const CustomReportDataset({
    required this.filter,
    required this.stats,
    required this.transactions,
    required this.groups,
    this.isEmpty = false,
  });

  factory CustomReportDataset.empty() => CustomReportDataset(
        filter: CustomReportFilter.empty(),
        stats: CustomReportStats.zero(),
        transactions: const [],
        groups: const [],
        isEmpty: true,
      );

  CustomReportDataset copyWith({
    CustomReportFilter? filter,
    CustomReportStats? stats,
    List<TransactionEntity>? transactions,
    List<CustomReportGroup>? groups,
    bool? isEmpty,
  }) {
    return CustomReportDataset(
      filter: filter ?? this.filter,
      stats: stats ?? this.stats,
      transactions: transactions ?? this.transactions,
      groups: groups ?? this.groups,
      isEmpty: isEmpty ?? this.isEmpty,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CustomReportDataset &&
        other.filter == filter &&
        other.stats == stats &&
        listEquals(other.transactions, transactions) &&
        listEquals(other.groups, groups) &&
        other.isEmpty == isEmpty;
  }

  @override
  int get hashCode => Object.hash(
        filter,
        stats,
        Object.hashAll(transactions),
        Object.hashAll(groups),
        isEmpty,
      );
}
