import 'package:fintrack/core/utils/collection_equality.dart';

class MonthlySummary {
  final double income;
  final double expense;
  final double savings;
  final double cashFlow;

  const MonthlySummary({
    required this.income,
    required this.expense,
    required this.savings,
    required this.cashFlow,
  });

  factory MonthlySummary.zero() => const MonthlySummary(
        income: 0.0,
        expense: 0.0,
        savings: 0.0,
        cashFlow: 0.0,
      );

  MonthlySummary copyWith({
    double? income,
    double? expense,
    double? savings,
    double? cashFlow,
  }) {
    return MonthlySummary(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      cashFlow: cashFlow ?? this.cashFlow,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlySummary &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.cashFlow == cashFlow;
  }

  @override
  int get hashCode => Object.hash(income, expense, savings, cashFlow);
}

class MonthlyDayBreakdown {
  final DateTime date;
  final String weekday;
  final double income;
  final double expense;
  final double savings;
  final int transactionCount;

  const MonthlyDayBreakdown({
    required this.date,
    required this.weekday,
    required this.income,
    required this.expense,
    required this.savings,
    required this.transactionCount,
  });

  MonthlyDayBreakdown copyWith({
    DateTime? date,
    String? weekday,
    double? income,
    double? expense,
    double? savings,
    int? transactionCount,
  }) {
    return MonthlyDayBreakdown(
      date: date ?? this.date,
      weekday: weekday ?? this.weekday,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      transactionCount: transactionCount ?? this.transactionCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyDayBreakdown &&
        other.date == date &&
        other.weekday == weekday &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.transactionCount == transactionCount;
  }

  @override
  int get hashCode => Object.hash(date, weekday, income, expense, savings, transactionCount);
}

class MonthlyCategoryBreakdown {
  final String category;
  final double amount;
  final double percentage;
  final int transactionCount;
  final String trend; // "up", "down", "stable" or percentage

  const MonthlyCategoryBreakdown({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
    required this.trend,
  });

  MonthlyCategoryBreakdown copyWith({
    String? category,
    double? amount,
    double? percentage,
    int? transactionCount,
    String? trend,
  }) {
    return MonthlyCategoryBreakdown(
      category: category ?? this.category,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      transactionCount: transactionCount ?? this.transactionCount,
      trend: trend ?? this.trend,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyCategoryBreakdown &&
        other.category == category &&
        other.amount == amount &&
        other.percentage == percentage &&
        other.transactionCount == transactionCount &&
        other.trend == trend;
  }

  @override
  int get hashCode => Object.hash(category, amount, percentage, transactionCount, trend);
}

class MonthlyStatistics {
  final int totalTransactions;
  final int incomeTransactions;
  final int expenseTransactions;
  final double averageDailyExpense;
  final double averageDailyIncome;
  final double averageTransaction;
  final double largestExpense;
  final double largestIncome;
  final double netSavings;
  final MonthlyDayBreakdown? mostActiveDay;
  final MonthlyDayBreakdown? leastActiveDay;

  const MonthlyStatistics({
    required this.totalTransactions,
    required this.incomeTransactions,
    required this.expenseTransactions,
    required this.averageDailyExpense,
    required this.averageDailyIncome,
    required this.averageTransaction,
    required this.largestExpense,
    required this.largestIncome,
    required this.netSavings,
    required this.mostActiveDay,
    required this.leastActiveDay,
  });

  factory MonthlyStatistics.zero() => const MonthlyStatistics(
        totalTransactions: 0,
        incomeTransactions: 0,
        expenseTransactions: 0,
        averageDailyExpense: 0,
        averageDailyIncome: 0,
        averageTransaction: 0,
        largestExpense: 0,
        largestIncome: 0,
        netSavings: 0,
        mostActiveDay: null,
        leastActiveDay: null,
      );

  MonthlyStatistics copyWith({
    int? totalTransactions,
    int? incomeTransactions,
    int? expenseTransactions,
    double? averageDailyExpense,
    double? averageDailyIncome,
    double? averageTransaction,
    double? largestExpense,
    double? largestIncome,
    double? netSavings,
    MonthlyDayBreakdown? mostActiveDay,
    MonthlyDayBreakdown? leastActiveDay,
  }) {
    return MonthlyStatistics(
      totalTransactions: totalTransactions ?? this.totalTransactions,
      incomeTransactions: incomeTransactions ?? this.incomeTransactions,
      expenseTransactions: expenseTransactions ?? this.expenseTransactions,
      averageDailyExpense: averageDailyExpense ?? this.averageDailyExpense,
      averageDailyIncome: averageDailyIncome ?? this.averageDailyIncome,
      averageTransaction: averageTransaction ?? this.averageTransaction,
      largestExpense: largestExpense ?? this.largestExpense,
      largestIncome: largestIncome ?? this.largestIncome,
      netSavings: netSavings ?? this.netSavings,
      mostActiveDay: mostActiveDay ?? this.mostActiveDay,
      leastActiveDay: leastActiveDay ?? this.leastActiveDay,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyStatistics &&
        other.totalTransactions == totalTransactions &&
        other.incomeTransactions == incomeTransactions &&
        other.expenseTransactions == expenseTransactions &&
        other.averageDailyExpense == averageDailyExpense &&
        other.averageDailyIncome == averageDailyIncome &&
        other.averageTransaction == averageTransaction &&
        other.largestExpense == largestExpense &&
        other.largestIncome == largestIncome &&
        other.netSavings == netSavings &&
        other.mostActiveDay == mostActiveDay &&
        other.leastActiveDay == leastActiveDay;
  }

  @override
  int get hashCode => Object.hash(
        totalTransactions,
        incomeTransactions,
        expenseTransactions,
        averageDailyExpense,
        averageDailyIncome,
        averageTransaction,
        largestExpense,
        largestIncome,
        netSavings,
        mostActiveDay,
        leastActiveDay,
      );
}

class MonthlyBudgetProgress {
  final double budgetLimit;
  final double spent;
  final double remaining;
  final double utilization; // spent / budgetLimit, 0 to 1
  final String status; // Safe, Warning, Critical, Exceeded, Completed
  final List<String> exceededCategories;
  final List<String> safeCategories;
  final int categoryBudgetsCount;

  const MonthlyBudgetProgress({
    required this.budgetLimit,
    required this.spent,
    required this.remaining,
    required this.utilization,
    required this.status,
    required this.exceededCategories,
    required this.safeCategories,
    required this.categoryBudgetsCount,
  });

  factory MonthlyBudgetProgress.zero() => const MonthlyBudgetProgress(
        budgetLimit: 0.0,
        spent: 0.0,
        remaining: 0.0,
        utilization: 0.0,
        status: 'Safe',
        exceededCategories: [],
        safeCategories: [],
        categoryBudgetsCount: 0,
      );

  MonthlyBudgetProgress copyWith({
    double? budgetLimit,
    double? spent,
    double? remaining,
    double? utilization,
    String? status,
    List<String>? exceededCategories,
    List<String>? safeCategories,
    int? categoryBudgetsCount,
  }) {
    return MonthlyBudgetProgress(
      budgetLimit: budgetLimit ?? this.budgetLimit,
      spent: spent ?? this.spent,
      remaining: remaining ?? this.remaining,
      utilization: utilization ?? this.utilization,
      status: status ?? this.status,
      exceededCategories: exceededCategories ?? this.exceededCategories,
      safeCategories: safeCategories ?? this.safeCategories,
      categoryBudgetsCount: categoryBudgetsCount ?? this.categoryBudgetsCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyBudgetProgress &&
        other.budgetLimit == budgetLimit &&
        other.spent == spent &&
        other.remaining == remaining &&
        other.utilization == utilization &&
        other.status == status &&
        listEquals(other.exceededCategories, exceededCategories) &&
        listEquals(other.safeCategories, safeCategories) &&
        other.categoryBudgetsCount == categoryBudgetsCount;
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
      );
}

class MonthlyComparison {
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

  const MonthlyComparison({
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

  factory MonthlyComparison.zero() => const MonthlyComparison(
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

  MonthlyComparison copyWith({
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
    return MonthlyComparison(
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
    return other is MonthlyComparison &&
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

class MonthlyScore {
  final double score;
  final String grade;
  final String status;
  final List<String> factors;

  const MonthlyScore({
    required this.score,
    required this.grade,
    required this.status,
    required this.factors,
  });

  factory MonthlyScore.zero() => const MonthlyScore(
        score: 0.0,
        grade: 'F',
        status: 'Needs Attention',
        factors: [],
      );

  MonthlyScore copyWith({
    double? score,
    String? grade,
    String? status,
    List<String>? factors,
  }) {
    return MonthlyScore(
      score: score ?? this.score,
      grade: grade ?? this.grade,
      status: status ?? this.status,
      factors: factors ?? this.factors,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyScore &&
        other.score == score &&
        other.grade == grade &&
        other.status == status &&
        listEquals(other.factors, factors);
  }

  @override
  int get hashCode => Object.hash(score, grade, status, Object.hashAll(factors));
}

class MonthlyTransactionItem {
  final String id;
  final DateTime date;
  final String title;
  final String type;
  final String category;
  final double amount;

  const MonthlyTransactionItem({
    required this.id,
    required this.date,
    required this.title,
    required this.type,
    required this.category,
    required this.amount,
  });

  MonthlyTransactionItem copyWith({
    String? id,
    DateTime? date,
    String? title,
    String? type,
    String? category,
    double? amount,
  }) {
    return MonthlyTransactionItem(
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
    return other is MonthlyTransactionItem &&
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

class MonthlyReportExportHooks {
  final bool pdf;
  final bool excel;
  final bool csv;
  final bool share;
  final bool print;

  const MonthlyReportExportHooks({
    required this.pdf,
    required this.excel,
    required this.csv,
    required this.share,
    required this.print,
  });

  factory MonthlyReportExportHooks.enabled() => const MonthlyReportExportHooks(
        pdf: true,
        excel: true,
        csv: true,
        share: true,
        print: true,
      );

  MonthlyReportExportHooks copyWith({
    bool? pdf,
    bool? excel,
    bool? csv,
    bool? share,
    bool? print,
  }) {
    return MonthlyReportExportHooks(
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
    return other is MonthlyReportExportHooks &&
        other.pdf == pdf &&
        other.excel == excel &&
        other.csv == csv &&
        other.share == share &&
        other.print == print;
  }

  @override
  int get hashCode => Object.hash(pdf, excel, csv, share, print);
}

class MonthlyReport {
  final DateTime monthStart;
  final DateTime monthEnd;
  final MonthlySummary summary;
  final MonthlyStatistics statistics;
  final MonthlyBudgetProgress budgetProgress;
  final List<MonthlyCategoryBreakdown> categories;
  final List<MonthlyDayBreakdown> dailyBreakdown;
  final List<MonthlyTransactionItem> timeline;
  final MonthlyComparison comparison;
  final MonthlyScore score;
  final List<String> recommendations;
  final MonthlyReportExportHooks exportHooks;

  const MonthlyReport({
    required this.monthStart,
    required this.monthEnd,
    required this.summary,
    required this.statistics,
    required this.budgetProgress,
    required this.categories,
    required this.dailyBreakdown,
    required this.timeline,
    required this.comparison,
    required this.score,
    required this.recommendations,
    required this.exportHooks,
  });

  bool get isEmpty => statistics.totalTransactions == 0;

  MonthlyReport copyWith({
    DateTime? monthStart,
    DateTime? monthEnd,
    MonthlySummary? summary,
    MonthlyStatistics? statistics,
    MonthlyBudgetProgress? budgetProgress,
    List<MonthlyCategoryBreakdown>? categories,
    List<MonthlyDayBreakdown>? dailyBreakdown,
    List<MonthlyTransactionItem>? timeline,
    MonthlyComparison? comparison,
    MonthlyScore? score,
    List<String>? recommendations,
    MonthlyReportExportHooks? exportHooks,
  }) {
    return MonthlyReport(
      monthStart: monthStart ?? this.monthStart,
      monthEnd: monthEnd ?? this.monthEnd,
      summary: summary ?? this.summary,
      statistics: statistics ?? this.statistics,
      budgetProgress: budgetProgress ?? this.budgetProgress,
      categories: categories ?? this.categories,
      dailyBreakdown: dailyBreakdown ?? this.dailyBreakdown,
      timeline: timeline ?? this.timeline,
      comparison: comparison ?? this.comparison,
      score: score ?? this.score,
      recommendations: recommendations ?? this.recommendations,
      exportHooks: exportHooks ?? this.exportHooks,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyReport &&
        other.monthStart == monthStart &&
        other.monthEnd == monthEnd &&
        other.summary == summary &&
        other.statistics == statistics &&
        other.budgetProgress == budgetProgress &&
        listEquals(other.categories, categories) &&
        listEquals(other.dailyBreakdown, dailyBreakdown) &&
        listEquals(other.timeline, timeline) &&
        other.comparison == comparison &&
        other.score == score &&
        listEquals(other.recommendations, recommendations) &&
        other.exportHooks == exportHooks;
  }

  @override
  int get hashCode => Object.hash(
        monthStart,
        monthEnd,
        summary,
        statistics,
        budgetProgress,
        Object.hashAll(categories),
        Object.hashAll(dailyBreakdown),
        Object.hashAll(timeline),
        comparison,
        score,
        Object.hashAll(recommendations),
        exportHooks,
      );
}
