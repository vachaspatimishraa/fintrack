import 'package:fintrack/core/utils/collection_equality.dart';

/// Represents a single expense data point on the chart
class ExpensePoint {
  final DateTime date;
  final double amount;
  final double runningTotal;

  const ExpensePoint({
    required this.date,
    required this.amount,
    required this.runningTotal,
  });

  ExpensePoint copyWith({
    DateTime? date,
    double? amount,
    double? runningTotal,
  }) {
    return ExpensePoint(
      date: date ?? this.date,
      amount: amount ?? this.amount,
      runningTotal: runningTotal ?? this.runningTotal,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpensePoint &&
        other.date == date &&
        other.amount == amount &&
        other.runningTotal == runningTotal;
  }

  @override
  int get hashCode => Object.hash(date, amount, runningTotal);
}

/// Represents a category slice in the pie chart
class ExpenseCategorySlice {
  final String categoryName;
  final double amount;
  final double percentage;
  final int transactionCount;

  const ExpenseCategorySlice({
    required this.categoryName,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });

  ExpenseCategorySlice copyWith({
    String? categoryName,
    double? amount,
    double? percentage,
    int? transactionCount,
  }) {
    return ExpenseCategorySlice(
      categoryName: categoryName ?? this.categoryName,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      transactionCount: transactionCount ?? this.transactionCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpenseCategorySlice &&
        other.categoryName == categoryName &&
        other.amount == amount &&
        other.percentage == percentage &&
        other.transactionCount == transactionCount;
  }

  @override
  int get hashCode => Object.hash(categoryName, amount, percentage, transactionCount);
}

/// Represents an expense merchant
class MerchantSlice {
  final String merchantName;
  final double amount;
  final int transactionCount;
  final double percentage;

  const MerchantSlice({
    required this.merchantName,
    required this.amount,
    required this.transactionCount,
    required this.percentage,
  });

  MerchantSlice copyWith({
    String? merchantName,
    double? amount,
    int? transactionCount,
    double? percentage,
  }) {
    return MerchantSlice(
      merchantName: merchantName ?? this.merchantName,
      amount: amount ?? this.amount,
      transactionCount: transactionCount ?? this.transactionCount,
      percentage: percentage ?? this.percentage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MerchantSlice &&
        other.merchantName == merchantName &&
        other.amount == amount &&
        other.transactionCount == transactionCount &&
        other.percentage == percentage;
  }

  @override
  int get hashCode => Object.hash(merchantName, amount, transactionCount, percentage);
}

/// Represents the highest expense transaction
class HighestExpenseInfo {
  final String merchant;
  final double amount;
  final DateTime date;
  final String category;

  const HighestExpenseInfo({
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
  });

  HighestExpenseInfo copyWith({
    String? merchant,
    double? amount,
    DateTime? date,
    String? category,
  }) {
    return HighestExpenseInfo(
      merchant: merchant ?? this.merchant,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HighestExpenseInfo &&
        other.merchant == merchant &&
        other.amount == amount &&
        other.date == date &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(merchant, amount, date, category);
}

/// Represents the lowest expense transaction
class LowestExpenseInfo {
  final String merchant;
  final double amount;
  final DateTime date;
  final String category;

  const LowestExpenseInfo({
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
  });

  LowestExpenseInfo copyWith({
    String? merchant,
    double? amount,
    DateTime? date,
    String? category,
  }) {
    return LowestExpenseInfo(
      merchant: merchant ?? this.merchant,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LowestExpenseInfo &&
        other.merchant == merchant &&
        other.amount == amount &&
        other.date == date &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(merchant, amount, date, category);
}

/// Represents unusual/anomalous expenses
class UnusualExpense {
  final String merchant;
  final double amount;
  final DateTime date;
  final String category;
  final double zScore; // Standard deviations from mean
  final String reason; // Why it's unusual

  const UnusualExpense({
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
    required this.zScore,
    required this.reason,
  });

  UnusualExpense copyWith({
    String? merchant,
    double? amount,
    DateTime? date,
    String? category,
    double? zScore,
    String? reason,
  }) {
    return UnusualExpense(
      merchant: merchant ?? this.merchant,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      zScore: zScore ?? this.zScore,
      reason: reason ?? this.reason,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UnusualExpense &&
        other.merchant == merchant &&
        other.amount == amount &&
        other.date == date &&
        other.category == category &&
        other.zScore == zScore &&
        other.reason == reason;
  }

  @override
  int get hashCode => Object.hash(merchant, amount, date, category, zScore, reason);
}

/// Represents expense statistics across different time periods
class ExpenseStatistics {
  final double totalExpense;
  final double averageExpense;
  final double highestExpense;
  final double lowestExpense;
  final int expenseCount;
  final double averagePerDay;
  final double averagePerWeek;
  final double averagePerMonth;
  final double medianExpense;
  final double standardDeviation;

  const ExpenseStatistics({
    required this.totalExpense,
    required this.averageExpense,
    required this.highestExpense,
    required this.lowestExpense,
    required this.expenseCount,
    required this.averagePerDay,
    required this.averagePerWeek,
    required this.averagePerMonth,
    required this.medianExpense,
    required this.standardDeviation,
  });

  factory ExpenseStatistics.empty() {
    return const ExpenseStatistics(
      totalExpense: 0.0,
      averageExpense: 0.0,
      highestExpense: 0.0,
      lowestExpense: 0.0,
      expenseCount: 0,
      averagePerDay: 0.0,
      averagePerWeek: 0.0,
      averagePerMonth: 0.0,
      medianExpense: 0.0,
      standardDeviation: 0.0,
    );
  }

  ExpenseStatistics copyWith({
    double? totalExpense,
    double? averageExpense,
    double? highestExpense,
    double? lowestExpense,
    int? expenseCount,
    double? averagePerDay,
    double? averagePerWeek,
    double? averagePerMonth,
    double? medianExpense,
    double? standardDeviation,
  }) {
    return ExpenseStatistics(
      totalExpense: totalExpense ?? this.totalExpense,
      averageExpense: averageExpense ?? this.averageExpense,
      highestExpense: highestExpense ?? this.highestExpense,
      lowestExpense: lowestExpense ?? this.lowestExpense,
      expenseCount: expenseCount ?? this.expenseCount,
      averagePerDay: averagePerDay ?? this.averagePerDay,
      averagePerWeek: averagePerWeek ?? this.averagePerWeek,
      averagePerMonth: averagePerMonth ?? this.averagePerMonth,
      medianExpense: medianExpense ?? this.medianExpense,
      standardDeviation: standardDeviation ?? this.standardDeviation,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpenseStatistics &&
        other.totalExpense == totalExpense &&
        other.averageExpense == averageExpense &&
        other.highestExpense == highestExpense &&
        other.lowestExpense == lowestExpense &&
        other.expenseCount == expenseCount &&
        other.averagePerDay == averagePerDay &&
        other.averagePerWeek == averagePerWeek &&
        other.averagePerMonth == averagePerMonth &&
        other.medianExpense == medianExpense &&
        other.standardDeviation == standardDeviation;
  }

  @override
  int get hashCode => Object.hash(
        totalExpense,
        averageExpense,
        highestExpense,
        lowestExpense,
        expenseCount,
        averagePerDay,
        averagePerWeek,
        averagePerMonth,
        medianExpense,
        standardDeviation,
      );
}

/// Represents period comparison data
class ExpensePeriodComparison {
  final double currentPeriodExpense;
  final double previousPeriodExpense;
  final double growthPercentage;
  final bool isIncreasing;

  const ExpensePeriodComparison({
    required this.currentPeriodExpense,
    required this.previousPeriodExpense,
    required this.growthPercentage,
    required this.isIncreasing,
  });

  factory ExpensePeriodComparison.empty() {
    return const ExpensePeriodComparison(
      currentPeriodExpense: 0.0,
      previousPeriodExpense: 0.0,
      growthPercentage: 0.0,
      isIncreasing: false,
    );
  }

  ExpensePeriodComparison copyWith({
    double? currentPeriodExpense,
    double? previousPeriodExpense,
    double? growthPercentage,
    bool? isIncreasing,
  }) {
    return ExpensePeriodComparison(
      currentPeriodExpense: currentPeriodExpense ?? this.currentPeriodExpense,
      previousPeriodExpense: previousPeriodExpense ?? this.previousPeriodExpense,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      isIncreasing: isIncreasing ?? this.isIncreasing,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpensePeriodComparison &&
        other.currentPeriodExpense == currentPeriodExpense &&
        other.previousPeriodExpense == previousPeriodExpense &&
        other.growthPercentage == growthPercentage &&
        other.isIncreasing == isIncreasing;
  }

  @override
  int get hashCode => Object.hash(
        currentPeriodExpense,
        previousPeriodExpense,
        growthPercentage,
        isIncreasing,
      );
}

/// Represents expense data for a specific calendar day
class ExpenseCalendarDay {
  final DateTime date;
  final double totalExpense;
  final int expenseCount;
  final String topCategory;

  const ExpenseCalendarDay({
    required this.date,
    required this.totalExpense,
    required this.expenseCount,
    required this.topCategory,
  });

  ExpenseCalendarDay copyWith({
    DateTime? date,
    double? totalExpense,
    int? expenseCount,
    String? topCategory,
  }) {
    return ExpenseCalendarDay(
      date: date ?? this.date,
      totalExpense: totalExpense ?? this.totalExpense,
      expenseCount: expenseCount ?? this.expenseCount,
      topCategory: topCategory ?? this.topCategory,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpenseCalendarDay &&
        other.date == date &&
        other.totalExpense == totalExpense &&
        other.expenseCount == expenseCount &&
        other.topCategory == topCategory;
  }

  @override
  int get hashCode => Object.hash(date, totalExpense, expenseCount, topCategory);
}

/// Represents spending heatmap data
class SpendingHeatmapData {
  final DateTime date;
  final double amount;
  final int intensity; // 0-10 scale for heatmap color

  const SpendingHeatmapData({
    required this.date,
    required this.amount,
    required this.intensity,
  });

  SpendingHeatmapData copyWith({
    DateTime? date,
    double? amount,
    int? intensity,
  }) {
    return SpendingHeatmapData(
      date: date ?? this.date,
      amount: amount ?? this.amount,
      intensity: intensity ?? this.intensity,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpendingHeatmapData &&
        other.date == date &&
        other.amount == amount &&
        other.intensity == intensity;
  }

  @override
  int get hashCode => Object.hash(date, amount, intensity);
}

/// Represents expense health score
class ExpenseHealthScore {
  final double score; // 0-100
  final String grade; // A+, A, B+, B, C+, C, D, F
  final String status; // Excellent, Good, Fair, Poor, Critical
  final String recommendation;
  final List<String> insights;

  const ExpenseHealthScore({
    required this.score,
    required this.grade,
    required this.status,
    required this.recommendation,
    required this.insights,
  });

  ExpenseHealthScore copyWith({
    double? score,
    String? grade,
    String? status,
    String? recommendation,
    List<String>? insights,
  }) {
    return ExpenseHealthScore(
      score: score ?? this.score,
      grade: grade ?? this.grade,
      status: status ?? this.status,
      recommendation: recommendation ?? this.recommendation,
      insights: insights ?? this.insights,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpenseHealthScore &&
        other.score == score &&
        other.grade == grade &&
        other.status == status &&
        other.recommendation == recommendation &&
        listEquals(other.insights, insights);
  }

  @override
  int get hashCode => Object.hash(score, grade, status, recommendation, Object.hashAll(insights));
}

/// Represents recurring expense pattern
class RecurringExpensePattern {
  final String merchant;
  final String category;
  final double averageAmount;
  final int frequency; // days between occurrences
  final DateTime nextExpected;
  final int confidence; // 0-100

  const RecurringExpensePattern({
    required this.merchant,
    required this.category,
    required this.averageAmount,
    required this.frequency,
    required this.nextExpected,
    required this.confidence,
  });

  RecurringExpensePattern copyWith({
    String? merchant,
    String? category,
    double? averageAmount,
    int? frequency,
    DateTime? nextExpected,
    int? confidence,
  }) {
    return RecurringExpensePattern(
      merchant: merchant ?? this.merchant,
      category: category ?? this.category,
      averageAmount: averageAmount ?? this.averageAmount,
      frequency: frequency ?? this.frequency,
      nextExpected: nextExpected ?? this.nextExpected,
      confidence: confidence ?? this.confidence,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecurringExpensePattern &&
        other.merchant == merchant &&
        other.category == category &&
        other.averageAmount == averageAmount &&
        other.frequency == frequency &&
        other.nextExpected == nextExpected &&
        other.confidence == confidence;
  }

  @override
  int get hashCode => Object.hash(merchant, category, averageAmount, frequency, nextExpected, confidence);
}

/// Main expense report containing all analytics data
class ExpenseReport {
  final double totalExpense;
  final double growthPercentage;
  final double averageExpense;
  final double highestExpense;
  final double lowestExpense;
  final int expenseCount;
  final HighestExpenseInfo? highestExpenseInfo;
  final LowestExpenseInfo? lowestExpenseInfo;
  final List<ExpensePoint> points;
  final List<ExpenseCategorySlice> categories;
  final List<MerchantSlice> merchants;
  final ExpenseStatistics statistics;
  final ExpensePeriodComparison comparison;
  final List<ExpenseCalendarDay> calendarData;
  final List<UnusualExpense> unusualExpenses;
  final List<RecurringExpensePattern> recurringPatterns;
  final ExpenseHealthScore healthScore;
  final List<SpendingHeatmapData> heatmapData;

  const ExpenseReport({
    required this.totalExpense,
    required this.growthPercentage,
    required this.averageExpense,
    required this.highestExpense,
    required this.lowestExpense,
    required this.expenseCount,
    this.highestExpenseInfo,
    this.lowestExpenseInfo,
    required this.points,
    required this.categories,
    required this.merchants,
    required this.statistics,
    required this.comparison,
    required this.calendarData,
    required this.unusualExpenses,
    required this.recurringPatterns,
    required this.healthScore,
    required this.heatmapData,
  });

  factory ExpenseReport.empty() {
    return ExpenseReport(
      totalExpense: 0.0,
      growthPercentage: 0.0,
      averageExpense: 0.0,
      highestExpense: 0.0,
      lowestExpense: 0.0,
      expenseCount: 0,
      highestExpenseInfo: null,
      lowestExpenseInfo: null,
      points: const [],
      categories: const [],
      merchants: const [],
      statistics: ExpenseStatistics.empty(),
      comparison: ExpensePeriodComparison.empty(),
      calendarData: const [],
      unusualExpenses: const [],
      recurringPatterns: const [],
      healthScore: const ExpenseHealthScore(
        score: 0,
        grade: 'F',
        status: 'Critical',
        recommendation: 'No data available',
        insights: [],
      ),
      heatmapData: const [],
    );
  }

  ExpenseReport copyWith({
    double? totalExpense,
    double? growthPercentage,
    double? averageExpense,
    double? highestExpense,
    double? lowestExpense,
    int? expenseCount,
    HighestExpenseInfo? highestExpenseInfo,
    LowestExpenseInfo? lowestExpenseInfo,
    List<ExpensePoint>? points,
    List<ExpenseCategorySlice>? categories,
    List<MerchantSlice>? merchants,
    ExpenseStatistics? statistics,
    ExpensePeriodComparison? comparison,
    List<ExpenseCalendarDay>? calendarData,
    List<UnusualExpense>? unusualExpenses,
    List<RecurringExpensePattern>? recurringPatterns,
    ExpenseHealthScore? healthScore,
    List<SpendingHeatmapData>? heatmapData,
  }) {
    return ExpenseReport(
      totalExpense: totalExpense ?? this.totalExpense,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      averageExpense: averageExpense ?? this.averageExpense,
      highestExpense: highestExpense ?? this.highestExpense,
      lowestExpense: lowestExpense ?? this.lowestExpense,
      expenseCount: expenseCount ?? this.expenseCount,
      highestExpenseInfo: highestExpenseInfo ?? this.highestExpenseInfo,
      lowestExpenseInfo: lowestExpenseInfo ?? this.lowestExpenseInfo,
      points: points ?? this.points,
      categories: categories ?? this.categories,
      merchants: merchants ?? this.merchants,
      statistics: statistics ?? this.statistics,
      comparison: comparison ?? this.comparison,
      calendarData: calendarData ?? this.calendarData,
      unusualExpenses: unusualExpenses ?? this.unusualExpenses,
      recurringPatterns: recurringPatterns ?? this.recurringPatterns,
      healthScore: healthScore ?? this.healthScore,
      heatmapData: heatmapData ?? this.heatmapData,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpenseReport &&
        other.totalExpense == totalExpense &&
        other.growthPercentage == growthPercentage &&
        other.averageExpense == averageExpense &&
        other.highestExpense == highestExpense &&
        other.lowestExpense == lowestExpense &&
        other.expenseCount == expenseCount &&
        other.highestExpenseInfo == highestExpenseInfo &&
        other.lowestExpenseInfo == lowestExpenseInfo &&
        listEquals(other.points, points) &&
        listEquals(other.categories, categories) &&
        listEquals(other.merchants, merchants) &&
        other.statistics == statistics &&
        other.comparison == comparison &&
        listEquals(other.calendarData, calendarData) &&
        listEquals(other.unusualExpenses, unusualExpenses) &&
        listEquals(other.recurringPatterns, recurringPatterns) &&
        other.healthScore == healthScore &&
        listEquals(other.heatmapData, heatmapData);
  }

  @override
  int get hashCode => Object.hash(
        totalExpense,
        growthPercentage,
        averageExpense,
        highestExpense,
        lowestExpense,
        expenseCount,
        highestExpenseInfo,
        lowestExpenseInfo,
        Object.hashAll(points),
        Object.hashAll(categories),
        Object.hashAll(merchants),
        statistics,
        comparison,
        Object.hashAll(calendarData),
        Object.hashAll(unusualExpenses),
        Object.hashAll(recurringPatterns),
        healthScore,
        Object.hashAll(heatmapData),
      );
}
