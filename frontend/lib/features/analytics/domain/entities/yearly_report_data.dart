import 'package:fintrack/core/utils/collection_equality.dart';

class YearlySummary {
  final double income;
  final double expense;
  final double savings;
  final double cashFlow;

  const YearlySummary({
    required this.income,
    required this.expense,
    required this.savings,
    required this.cashFlow,
  });

  factory YearlySummary.zero() => const YearlySummary(
        income: 0.0,
        expense: 0.0,
        savings: 0.0,
        cashFlow: 0.0,
      );

  YearlySummary copyWith({
    double? income,
    double? expense,
    double? savings,
    double? cashFlow,
  }) {
    return YearlySummary(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      cashFlow: cashFlow ?? this.cashFlow,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlySummary &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.cashFlow == cashFlow;
  }

  @override
  int get hashCode => Object.hash(income, expense, savings, cashFlow);
}

class YearlyMonthBreakdown {
  final int month;
  final String monthName;
  final double income;
  final double expense;
  final double savings;
  final double cashFlow;
  final String budgetStatus; // Safe, Warning, Critical, Exceeded

  const YearlyMonthBreakdown({
    required this.month,
    required this.monthName,
    required this.income,
    required this.expense,
    required this.savings,
    required this.cashFlow,
    required this.budgetStatus,
  });

  YearlyMonthBreakdown copyWith({
    int? month,
    String? monthName,
    double? income,
    double? expense,
    double? savings,
    double? cashFlow,
    String? budgetStatus,
  }) {
    return YearlyMonthBreakdown(
      month: month ?? this.month,
      monthName: monthName ?? this.monthName,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      cashFlow: cashFlow ?? this.cashFlow,
      budgetStatus: budgetStatus ?? this.budgetStatus,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyMonthBreakdown &&
        other.month == month &&
        other.monthName == monthName &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.cashFlow == cashFlow &&
        other.budgetStatus == budgetStatus;
  }

  @override
  int get hashCode => Object.hash(month, monthName, income, expense, savings, cashFlow, budgetStatus);
}

class YearlyCategoryBreakdown {
  final String category;
  final double amount;
  final double percentage;
  final int transactionCount;
  final String trend; // "up", "down", "stable"
  final double monthlyAverage;

  const YearlyCategoryBreakdown({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
    required this.trend,
    required this.monthlyAverage,
  });

  YearlyCategoryBreakdown copyWith({
    String? category,
    double? amount,
    double? percentage,
    int? transactionCount,
    String? trend,
    double? monthlyAverage,
  }) {
    return YearlyCategoryBreakdown(
      category: category ?? this.category,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      transactionCount: transactionCount ?? this.transactionCount,
      trend: trend ?? this.trend,
      monthlyAverage: monthlyAverage ?? this.monthlyAverage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyCategoryBreakdown &&
        other.category == category &&
        other.amount == amount &&
        other.percentage == percentage &&
        other.transactionCount == transactionCount &&
        other.trend == trend &&
        other.monthlyAverage == monthlyAverage;
  }

  @override
  int get hashCode => Object.hash(category, amount, percentage, transactionCount, trend, monthlyAverage);
}

class YearlyStatistics {
  final int totalTransactions;
  final int incomeTransactions;
  final int expenseTransactions;
  final double averageMonthlyExpense;
  final double averageMonthlyIncome;
  final double averageSavings;
  final double averageTransaction;
  final double netWorthGrowth; // final balance change or MoM balance change
  final double largestExpense;
  final double largestIncome;
  final String highestSpendingMonth;
  final String highestSavingMonth;
  final String lowestExpenseMonth;
  final String bestFinancialMonth;
  final String worstFinancialMonth;

  const YearlyStatistics({
    required this.totalTransactions,
    required this.incomeTransactions,
    required this.expenseTransactions,
    required this.averageMonthlyExpense,
    required this.averageMonthlyIncome,
    required this.averageSavings,
    required this.averageTransaction,
    required this.netWorthGrowth,
    required this.largestExpense,
    required this.largestIncome,
    required this.highestSpendingMonth,
    required this.highestSavingMonth,
    required this.lowestExpenseMonth,
    required this.bestFinancialMonth,
    required this.worstFinancialMonth,
  });

  factory YearlyStatistics.zero() => const YearlyStatistics(
        totalTransactions: 0,
        incomeTransactions: 0,
        expenseTransactions: 0,
        averageMonthlyExpense: 0,
        averageMonthlyIncome: 0,
        averageSavings: 0,
        averageTransaction: 0,
        netWorthGrowth: 0,
        largestExpense: 0,
        largestIncome: 0,
        highestSpendingMonth: 'None',
        highestSavingMonth: 'None',
        lowestExpenseMonth: 'None',
        bestFinancialMonth: 'None',
        worstFinancialMonth: 'None',
      );

  YearlyStatistics copyWith({
    int? totalTransactions,
    int? incomeTransactions,
    int? expenseTransactions,
    double? averageMonthlyExpense,
    double? averageMonthlyIncome,
    double? averageSavings,
    double? averageTransaction,
    double? netWorthGrowth,
    double? largestExpense,
    double? largestIncome,
    String? highestSpendingMonth,
    String? highestSavingMonth,
    String? lowestExpenseMonth,
    String? bestFinancialMonth,
    String? worstFinancialMonth,
  }) {
    return YearlyStatistics(
      totalTransactions: totalTransactions ?? this.totalTransactions,
      incomeTransactions: incomeTransactions ?? this.incomeTransactions,
      expenseTransactions: expenseTransactions ?? this.expenseTransactions,
      averageMonthlyExpense: averageMonthlyExpense ?? this.averageMonthlyExpense,
      averageMonthlyIncome: averageMonthlyIncome ?? this.averageMonthlyIncome,
      averageSavings: averageSavings ?? this.averageSavings,
      averageTransaction: averageTransaction ?? this.averageTransaction,
      netWorthGrowth: netWorthGrowth ?? this.netWorthGrowth,
      largestExpense: largestExpense ?? this.largestExpense,
      largestIncome: largestIncome ?? this.largestIncome,
      highestSpendingMonth: highestSpendingMonth ?? this.highestSpendingMonth,
      highestSavingMonth: highestSavingMonth ?? this.highestSavingMonth,
      lowestExpenseMonth: lowestExpenseMonth ?? this.lowestExpenseMonth,
      bestFinancialMonth: bestFinancialMonth ?? this.bestFinancialMonth,
      worstFinancialMonth: worstFinancialMonth ?? this.worstFinancialMonth,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyStatistics &&
        other.totalTransactions == totalTransactions &&
        other.incomeTransactions == incomeTransactions &&
        other.expenseTransactions == expenseTransactions &&
        other.averageMonthlyExpense == averageMonthlyExpense &&
        other.averageMonthlyIncome == averageMonthlyIncome &&
        other.averageSavings == averageSavings &&
        other.averageTransaction == averageTransaction &&
        other.netWorthGrowth == netWorthGrowth &&
        other.largestExpense == largestExpense &&
        other.largestIncome == largestIncome &&
        other.highestSpendingMonth == highestSpendingMonth &&
        other.highestSavingMonth == highestSavingMonth &&
        other.lowestExpenseMonth == lowestExpenseMonth &&
        other.bestFinancialMonth == bestFinancialMonth &&
        other.worstFinancialMonth == worstFinancialMonth;
  }

  @override
  int get hashCode => Object.hash(
        totalTransactions,
        incomeTransactions,
        expenseTransactions,
        averageMonthlyExpense,
        averageMonthlyIncome,
        averageSavings,
        averageTransaction,
        netWorthGrowth,
        largestExpense,
        largestIncome,
        highestSpendingMonth,
        highestSavingMonth,
        lowestExpenseMonth,
        bestFinancialMonth,
        worstFinancialMonth,
      );
}

class YearlyBudgetProgress {
  final double budgetLimit;
  final double spent;
  final double remaining;
  final double utilization; // spent / budgetLimit, 0 to 1
  final String status; // Safe, Warning, Critical, Exceeded, Completed
  final List<String> exceededCategories;
  final List<String> safeCategories;
  final int categoryBudgetsCount;
  final double complianceScore; // 0 to 100

  const YearlyBudgetProgress({
    required this.budgetLimit,
    required this.spent,
    required this.remaining,
    required this.utilization,
    required this.status,
    required this.exceededCategories,
    required this.safeCategories,
    required this.categoryBudgetsCount,
    required this.complianceScore,
  });

  factory YearlyBudgetProgress.zero() => const YearlyBudgetProgress(
        budgetLimit: 0.0,
        spent: 0.0,
        remaining: 0.0,
        utilization: 0.0,
        status: 'Safe',
        exceededCategories: [],
        safeCategories: [],
        categoryBudgetsCount: 0,
        complianceScore: 100.0,
      );

  YearlyBudgetProgress copyWith({
    double? budgetLimit,
    double? spent,
    double? remaining,
    double? utilization,
    String? status,
    List<String>? exceededCategories,
    List<String>? safeCategories,
    int? categoryBudgetsCount,
    double? complianceScore,
  }) {
    return YearlyBudgetProgress(
      budgetLimit: budgetLimit ?? this.budgetLimit,
      spent: spent ?? this.spent,
      remaining: remaining ?? this.remaining,
      utilization: utilization ?? this.utilization,
      status: status ?? this.status,
      exceededCategories: exceededCategories ?? this.exceededCategories,
      safeCategories: safeCategories ?? this.safeCategories,
      categoryBudgetsCount: categoryBudgetsCount ?? this.categoryBudgetsCount,
      complianceScore: complianceScore ?? this.complianceScore,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyBudgetProgress &&
        other.budgetLimit == budgetLimit &&
        other.spent == spent &&
        other.remaining == remaining &&
        other.utilization == utilization &&
        other.status == status &&
        listEquals(other.exceededCategories, exceededCategories) &&
        listEquals(other.safeCategories, safeCategories) &&
        other.categoryBudgetsCount == categoryBudgetsCount &&
        other.complianceScore == complianceScore;
  }

  @override
  int get hashCode => Object.hash(
        budgetLimit,
        spent,
        remaining,
        utilization,
        status,
        Object.hashAll(exceededCategories),
        Object.hashAll(safeCategories),
        categoryBudgetsCount,
        complianceScore,
      );
}

class YearlyComparison {
  final double incomeChange;
  final double expenseChange;
  final double savingsChange;
  final double cashFlowChange;
  final double incomeGrowthPercentage;
  final double expenseGrowthPercentage;
  final double savingsGrowthPercentage;
  final double cashFlowGrowthPercentage;
  final double budgetDifference;
  final double transactionDifference;

  const YearlyComparison({
    required this.incomeChange,
    required this.expenseChange,
    required this.savingsChange,
    required this.cashFlowChange,
    required this.incomeGrowthPercentage,
    required this.expenseGrowthPercentage,
    required this.savingsGrowthPercentage,
    required this.cashFlowGrowthPercentage,
    required this.budgetDifference,
    required this.transactionDifference,
  });

  factory YearlyComparison.zero() => const YearlyComparison(
        incomeChange: 0,
        expenseChange: 0,
        savingsChange: 0,
        cashFlowChange: 0,
        incomeGrowthPercentage: 0,
        expenseGrowthPercentage: 0,
        savingsGrowthPercentage: 0,
        cashFlowGrowthPercentage: 0,
        budgetDifference: 0,
        transactionDifference: 0,
      );

  YearlyComparison copyWith({
    double? incomeChange,
    double? expenseChange,
    double? savingsChange,
    double? cashFlowChange,
    double? incomeGrowthPercentage,
    double? expenseGrowthPercentage,
    double? savingsGrowthPercentage,
    double? cashFlowGrowthPercentage,
    double? budgetDifference,
    double? transactionDifference,
  }) {
    return YearlyComparison(
      incomeChange: incomeChange ?? this.incomeChange,
      expenseChange: expenseChange ?? this.expenseChange,
      savingsChange: savingsChange ?? this.savingsChange,
      cashFlowChange: cashFlowChange ?? this.cashFlowChange,
      incomeGrowthPercentage: incomeGrowthPercentage ?? this.incomeGrowthPercentage,
      expenseGrowthPercentage: expenseGrowthPercentage ?? this.expenseGrowthPercentage,
      savingsGrowthPercentage: savingsGrowthPercentage ?? this.savingsGrowthPercentage,
      cashFlowGrowthPercentage: cashFlowGrowthPercentage ?? this.cashFlowGrowthPercentage,
      budgetDifference: budgetDifference ?? this.budgetDifference,
      transactionDifference: transactionDifference ?? this.transactionDifference,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyComparison &&
        other.incomeChange == incomeChange &&
        other.expenseChange == expenseChange &&
        other.savingsChange == savingsChange &&
        other.cashFlowChange == cashFlowChange &&
        other.incomeGrowthPercentage == incomeGrowthPercentage &&
        other.expenseGrowthPercentage == expenseGrowthPercentage &&
        other.savingsGrowthPercentage == savingsGrowthPercentage &&
        other.cashFlowGrowthPercentage == cashFlowGrowthPercentage &&
        other.budgetDifference == budgetDifference &&
        other.transactionDifference == transactionDifference;
  }

  @override
  int get hashCode => Object.hash(
        incomeChange,
        expenseChange,
        savingsChange,
        cashFlowChange,
        incomeGrowthPercentage,
        expenseGrowthPercentage,
        savingsGrowthPercentage,
        cashFlowGrowthPercentage,
        budgetDifference,
        transactionDifference,
      );
}

class YearlyHealth {
  final double score;
  final String grade;
  final String status;
  final List<String> factors;

  const YearlyHealth({
    required this.score,
    required this.grade,
    required this.status,
    required this.factors,
  });

  factory YearlyHealth.zero() => const YearlyHealth(
        score: 0.0,
        grade: 'F',
        status: 'Needs Attention',
        factors: [],
      );

  YearlyHealth copyWith({
    double? score,
    String? grade,
    String? status,
    List<String>? factors,
  }) {
    return YearlyHealth(
      score: score ?? this.score,
      grade: grade ?? this.grade,
      status: status ?? this.status,
      factors: factors ?? this.factors,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyHealth &&
        other.score == score &&
        other.grade == grade &&
        other.status == status &&
        listEquals(other.factors, factors);
  }

  @override
  int get hashCode => Object.hash(score, grade, status, Object.hashAll(factors));
}

class YearlyTransactionItem {
  final String id;
  final DateTime date;
  final String title;
  final String type;
  final String category;
  final double amount;

  const YearlyTransactionItem({
    required this.id,
    required this.date,
    required this.title,
    required this.type,
    required this.category,
    required this.amount,
  });

  YearlyTransactionItem copyWith({
    String? id,
    DateTime? date,
    String? title,
    String? type,
    String? category,
    double? amount,
  }) {
    return YearlyTransactionItem(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyTransactionItem &&
        other.id == id &&
        other.date == date &&
        other.title == title &&
        other.type == type &&
        other.category == category &&
        other.amount == amount;
  }

  @override
  int get hashCode => Object.hash(id, date, title, type, category, amount);
}

class YearlyReportExportHooks {
  final bool pdf;
  final bool excel;
  final bool csv;
  final bool share;
  final bool print;

  const YearlyReportExportHooks({
    required this.pdf,
    required this.excel,
    required this.csv,
    required this.share,
    required this.print,
  });

  factory YearlyReportExportHooks.enabled() => const YearlyReportExportHooks(
        pdf: true,
        excel: true,
        csv: true,
        share: true,
        print: true,
      );

  YearlyReportExportHooks copyWith({
    bool? pdf,
    bool? excel,
    bool? csv,
    bool? share,
    bool? print,
  }) {
    return YearlyReportExportHooks(
      pdf: pdf ?? this.pdf,
      excel: excel ?? this.excel,
      csv: csv ?? this.csv,
      share: share ?? this.share,
      print: print ?? this.print,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyReportExportHooks &&
        other.pdf == pdf &&
        other.excel == excel &&
        other.csv == csv &&
        other.share == share &&
        other.print == print;
  }

  @override
  int get hashCode => Object.hash(pdf, excel, csv, share, print);
}

class YearlyReport {
  final DateTime yearStart;
  final DateTime yearEnd;
  final YearlySummary summary;
  final YearlyStatistics statistics;
  final YearlyBudgetProgress budgetProgress;
  final List<YearlyCategoryBreakdown> categories;
  final List<YearlyMonthBreakdown> monthlyBreakdown;
  final List<YearlyTransactionItem> timeline;
  final YearlyComparison comparison;
  final YearlyHealth health;
  final List<String> insights;
  final YearlyReportExportHooks exportHooks;

  const YearlyReport({
    required this.yearStart,
    required this.yearEnd,
    required this.summary,
    required this.statistics,
    required this.budgetProgress,
    required this.categories,
    required this.monthlyBreakdown,
    required this.timeline,
    required this.comparison,
    required this.health,
    required this.insights,
    required this.exportHooks,
  });

  bool get isEmpty => statistics.totalTransactions == 0;

  YearlyReport copyWith({
    DateTime? yearStart,
    DateTime? yearEnd,
    YearlySummary? summary,
    YearlyStatistics? statistics,
    YearlyBudgetProgress? budgetProgress,
    List<YearlyCategoryBreakdown>? categories,
    List<YearlyMonthBreakdown>? monthlyBreakdown,
    List<YearlyTransactionItem>? timeline,
    YearlyComparison? comparison,
    YearlyHealth? health,
    List<String>? insights,
    YearlyReportExportHooks? exportHooks,
  }) {
    return YearlyReport(
      yearStart: yearStart ?? this.yearStart,
      yearEnd: yearEnd ?? this.yearEnd,
      summary: summary ?? this.summary,
      statistics: statistics ?? this.statistics,
      budgetProgress: budgetProgress ?? this.budgetProgress,
      categories: categories ?? this.categories,
      monthlyBreakdown: monthlyBreakdown ?? this.monthlyBreakdown,
      timeline: timeline ?? this.timeline,
      comparison: comparison ?? this.comparison,
      health: health ?? this.health,
      insights: insights ?? this.insights,
      exportHooks: exportHooks ?? this.exportHooks,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is YearlyReport &&
        other.yearStart == yearStart &&
        other.yearEnd == yearEnd &&
        other.summary == summary &&
        other.statistics == statistics &&
        other.budgetProgress == budgetProgress &&
        listEquals(other.categories, categories) &&
        listEquals(other.monthlyBreakdown, monthlyBreakdown) &&
        listEquals(other.timeline, timeline) &&
        other.comparison == comparison &&
        other.health == health &&
        listEquals(other.insights, insights) &&
        other.exportHooks == exportHooks;
  }

  @override
  int get hashCode => Object.hash(
        yearStart,
        yearEnd,
        summary,
        statistics,
        budgetProgress,
        Object.hashAll(categories),
        Object.hashAll(monthlyBreakdown),
        Object.hashAll(timeline),
        comparison,
        health,
        Object.hashAll(insights),
        exportHooks,
      );
}
