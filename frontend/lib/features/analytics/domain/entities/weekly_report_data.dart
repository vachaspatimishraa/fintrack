import 'package:fintrack/core/utils/collection_equality.dart';

class WeeklySummary {
  final double income;
  final double expense;
  final double savings;
  final double cashFlow;

  const WeeklySummary({
    required this.income,
    required this.expense,
    required this.savings,
    required this.cashFlow,
  });

  WeeklySummary copyWith({
    double? income,
    double? expense,
    double? savings,
    double? cashFlow,
  }) {
    return WeeklySummary(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      savings: savings ?? this.savings,
      cashFlow: cashFlow ?? this.cashFlow,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeeklySummary &&
        other.income == income &&
        other.expense == expense &&
        other.savings == savings &&
        other.cashFlow == cashFlow;
  }

  @override
  int get hashCode => Object.hash(income, expense, savings, cashFlow);
}

class WeeklyDayBreakdown {
  final DateTime date;
  final String weekday;
  final double income;
  final double expense;
  final double savings;
  final int transactionCount;

  const WeeklyDayBreakdown({
    required this.date,
    required this.weekday,
    required this.income,
    required this.expense,
    required this.savings,
    required this.transactionCount,
  });

  WeeklyDayBreakdown copyWith({
    DateTime? date,
    String? weekday,
    double? income,
    double? expense,
    double? savings,
    int? transactionCount,
  }) {
    return WeeklyDayBreakdown(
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
    return other is WeeklyDayBreakdown &&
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

class WeeklyCategoryBreakdown {
  final String category;
  final double amount;
  final double percentage;
  final int transactionCount;

  const WeeklyCategoryBreakdown({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });

  WeeklyCategoryBreakdown copyWith({
    String? category,
    double? amount,
    double? percentage,
    int? transactionCount,
  }) {
    return WeeklyCategoryBreakdown(
      category: category ?? this.category,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      transactionCount: transactionCount ?? this.transactionCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeeklyCategoryBreakdown &&
        other.category == category &&
        other.amount == amount &&
        other.percentage == percentage &&
        other.transactionCount == transactionCount;
  }

  @override
  int get hashCode => Object.hash(category, amount, percentage, transactionCount);
}

class WeeklyStatistics {
  final int totalTransactions;
  final int incomeTransactions;
  final int expenseTransactions;
  final double averageDailyExpense;
  final double averageDailyIncome;
  final double averageTransaction;
  final double largestExpense;
  final double largestIncome;
  final WeeklyDayBreakdown? mostActiveDay;
  final WeeklyDayBreakdown? leastActiveDay;

  const WeeklyStatistics({
    required this.totalTransactions,
    required this.incomeTransactions,
    required this.expenseTransactions,
    required this.averageDailyExpense,
    required this.averageDailyIncome,
    required this.averageTransaction,
    required this.largestExpense,
    required this.largestIncome,
    required this.mostActiveDay,
    required this.leastActiveDay,
  });

  WeeklyStatistics copyWith({
    int? totalTransactions,
    int? incomeTransactions,
    int? expenseTransactions,
    double? averageDailyExpense,
    double? averageDailyIncome,
    double? averageTransaction,
    double? largestExpense,
    double? largestIncome,
    WeeklyDayBreakdown? mostActiveDay,
    WeeklyDayBreakdown? leastActiveDay,
  }) {
    return WeeklyStatistics(
      totalTransactions: totalTransactions ?? this.totalTransactions,
      incomeTransactions: incomeTransactions ?? this.incomeTransactions,
      expenseTransactions: expenseTransactions ?? this.expenseTransactions,
      averageDailyExpense: averageDailyExpense ?? this.averageDailyExpense,
      averageDailyIncome: averageDailyIncome ?? this.averageDailyIncome,
      averageTransaction: averageTransaction ?? this.averageTransaction,
      largestExpense: largestExpense ?? this.largestExpense,
      largestIncome: largestIncome ?? this.largestIncome,
      mostActiveDay: mostActiveDay ?? this.mostActiveDay,
      leastActiveDay: leastActiveDay ?? this.leastActiveDay,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeeklyStatistics &&
        other.totalTransactions == totalTransactions &&
        other.incomeTransactions == incomeTransactions &&
        other.expenseTransactions == expenseTransactions &&
        other.averageDailyExpense == averageDailyExpense &&
        other.averageDailyIncome == averageDailyIncome &&
        other.averageTransaction == averageTransaction &&
        other.largestExpense == largestExpense &&
        other.largestIncome == largestIncome &&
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
        mostActiveDay,
        leastActiveDay,
      );
}

class WeeklyComparison {
  final double incomeChange;
  final double expenseChange;
  final double savingsChange;
  final double cashFlowChange;
  final double incomeGrowthPercentage;
  final double expenseGrowthPercentage;
  final double savingsGrowthPercentage;
  final double cashFlowGrowthPercentage;

  const WeeklyComparison({
    required this.incomeChange,
    required this.expenseChange,
    required this.savingsChange,
    required this.cashFlowChange,
    required this.incomeGrowthPercentage,
    required this.expenseGrowthPercentage,
    required this.savingsGrowthPercentage,
    required this.cashFlowGrowthPercentage,
  });

  WeeklyComparison copyWith({
    double? incomeChange,
    double? expenseChange,
    double? savingsChange,
    double? cashFlowChange,
    double? incomeGrowthPercentage,
    double? expenseGrowthPercentage,
    double? savingsGrowthPercentage,
    double? cashFlowGrowthPercentage,
  }) {
    return WeeklyComparison(
      incomeChange: incomeChange ?? this.incomeChange,
      expenseChange: expenseChange ?? this.expenseChange,
      savingsChange: savingsChange ?? this.savingsChange,
      cashFlowChange: cashFlowChange ?? this.cashFlowChange,
      incomeGrowthPercentage: incomeGrowthPercentage ?? this.incomeGrowthPercentage,
      expenseGrowthPercentage: expenseGrowthPercentage ?? this.expenseGrowthPercentage,
      savingsGrowthPercentage: savingsGrowthPercentage ?? this.savingsGrowthPercentage,
      cashFlowGrowthPercentage: cashFlowGrowthPercentage ?? this.cashFlowGrowthPercentage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeeklyComparison &&
        other.incomeChange == incomeChange &&
        other.expenseChange == expenseChange &&
        other.savingsChange == savingsChange &&
        other.cashFlowChange == cashFlowChange &&
        other.incomeGrowthPercentage == incomeGrowthPercentage &&
        other.expenseGrowthPercentage == expenseGrowthPercentage &&
        other.savingsGrowthPercentage == savingsGrowthPercentage &&
        other.cashFlowGrowthPercentage == cashFlowGrowthPercentage;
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
      );
}

class WeeklyScore {
  final double score;
  final String grade;
  final String status;
  final List<String> factors;

  const WeeklyScore({
    required this.score,
    required this.grade,
    required this.status,
    required this.factors,
  });

  WeeklyScore copyWith({
    double? score,
    String? grade,
    String? status,
    List<String>? factors,
  }) {
    return WeeklyScore(
      score: score ?? this.score,
      grade: grade ?? this.grade,
      status: status ?? this.status,
      factors: factors ?? this.factors,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeeklyScore &&
        other.score == score &&
        other.grade == grade &&
        other.status == status &&
        listEquals(other.factors, factors);
  }

  @override
  int get hashCode => Object.hash(score, grade, status, Object.hashAll(factors));
}

class WeeklyTransactionItem {
  final String id;
  final DateTime date;
  final String title;
  final String type;
  final String category;
  final double amount;

  const WeeklyTransactionItem({
    required this.id,
    required this.date,
    required this.title,
    required this.type,
    required this.category,
    required this.amount,
  });

  WeeklyTransactionItem copyWith({
    String? id,
    DateTime? date,
    String? title,
    String? type,
    String? category,
    double? amount,
  }) {
    return WeeklyTransactionItem(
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
    return other is WeeklyTransactionItem &&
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

class WeeklyReportExportHooks {
  final bool pdf;
  final bool excel;
  final bool csv;
  final bool share;
  final bool print;

  const WeeklyReportExportHooks({
    required this.pdf,
    required this.excel,
    required this.csv,
    required this.share,
    required this.print,
  });

  factory WeeklyReportExportHooks.enabled() => const WeeklyReportExportHooks(
        pdf: true,
        excel: true,
        csv: true,
        share: true,
        print: true,
      );

  WeeklyReportExportHooks copyWith({
    bool? pdf,
    bool? excel,
    bool? csv,
    bool? share,
    bool? print,
  }) {
    return WeeklyReportExportHooks(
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
    return other is WeeklyReportExportHooks &&
        other.pdf == pdf &&
        other.excel == excel &&
        other.csv == csv &&
        other.share == share &&
        other.print == print;
  }

  @override
  int get hashCode => Object.hash(pdf, excel, csv, share, print);
}

class WeeklyReport {
  final DateTime weekStart;
  final DateTime weekEnd;
  final WeeklySummary summary;
  final WeeklyStatistics statistics;
  final List<WeeklyCategoryBreakdown> categories;
  final List<WeeklyDayBreakdown> dailyBreakdown;
  final List<WeeklyTransactionItem> timeline;
  final WeeklyComparison comparison;
  final WeeklyScore score;
  final List<String> recommendations;
  final WeeklyReportExportHooks exportHooks;

  const WeeklyReport({
    required this.weekStart,
    required this.weekEnd,
    required this.summary,
    required this.statistics,
    required this.categories,
    required this.dailyBreakdown,
    required this.timeline,
    required this.comparison,
    required this.score,
    required this.recommendations,
    required this.exportHooks,
  });

  bool get isEmpty => statistics.totalTransactions == 0;

  WeeklyReport copyWith({
    DateTime? weekStart,
    DateTime? weekEnd,
    WeeklySummary? summary,
    WeeklyStatistics? statistics,
    List<WeeklyCategoryBreakdown>? categories,
    List<WeeklyDayBreakdown>? dailyBreakdown,
    List<WeeklyTransactionItem>? timeline,
    WeeklyComparison? comparison,
    WeeklyScore? score,
    List<String>? recommendations,
    WeeklyReportExportHooks? exportHooks,
  }) {
    return WeeklyReport(
      weekStart: weekStart ?? this.weekStart,
      weekEnd: weekEnd ?? this.weekEnd,
      summary: summary ?? this.summary,
      statistics: statistics ?? this.statistics,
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
    return other is WeeklyReport &&
        other.weekStart == weekStart &&
        other.weekEnd == weekEnd &&
        other.summary == summary &&
        other.statistics == statistics &&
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
        weekStart,
        weekEnd,
        summary,
        statistics,
        Object.hashAll(categories),
        Object.hashAll(dailyBreakdown),
        Object.hashAll(timeline),
        comparison,
        score,
        Object.hashAll(recommendations),
        exportHooks,
      );
}
