import 'package:fintrack/core/utils/collection_equality.dart';

/// Represents a single income data point on the chart
class IncomePoint {
  final DateTime date;
  final double amount;
  final double runningTotal;

  const IncomePoint({
    required this.date,
    required this.amount,
    required this.runningTotal,
  });

  IncomePoint copyWith({
    DateTime? date,
    double? amount,
    double? runningTotal,
  }) {
    return IncomePoint(
      date: date ?? this.date,
      amount: amount ?? this.amount,
      runningTotal: runningTotal ?? this.runningTotal,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IncomePoint &&
        other.date == date &&
        other.amount == amount &&
        other.runningTotal == runningTotal;
  }

  @override
  int get hashCode => Object.hash(date, amount, runningTotal);
}

/// Represents a category slice in the pie chart
class CategorySlice {
  final String categoryName;
  final double amount;
  final double percentage;

  const CategorySlice({
    required this.categoryName,
    required this.amount,
    required this.percentage,
  });

  CategorySlice copyWith({
    String? categoryName,
    double? amount,
    double? percentage,
  }) {
    return CategorySlice(
      categoryName: categoryName ?? this.categoryName,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategorySlice &&
        other.categoryName == categoryName &&
        other.amount == amount &&
        other.percentage == percentage;
  }

  @override
  int get hashCode => Object.hash(categoryName, amount, percentage);
}

/// Represents an income source (e.g., salary, freelancing)
class SourceSlice {
  final String sourceName;
  final double amount;

  const SourceSlice({
    required this.sourceName,
    required this.amount,
  });

  SourceSlice copyWith({
    String? sourceName,
    double? amount,
  }) {
    return SourceSlice(
      sourceName: sourceName ?? this.sourceName,
      amount: amount ?? this.amount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SourceSlice &&
        other.sourceName == sourceName &&
        other.amount == amount;
  }

  @override
  int get hashCode => Object.hash(sourceName, amount);
}

/// Represents the largest income transaction
class LargestIncomeInfo {
  final String merchant;
  final double amount;
  final DateTime date;
  final String category;

  const LargestIncomeInfo({
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
  });

  LargestIncomeInfo copyWith({
    String? merchant,
    double? amount,
    DateTime? date,
    String? category,
  }) {
    return LargestIncomeInfo(
      merchant: merchant ?? this.merchant,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LargestIncomeInfo &&
        other.merchant == merchant &&
        other.amount == amount &&
        other.date == date &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(merchant, amount, date, category);
}

/// Represents smallest income transaction
class SmallestIncomeInfo {
  final String merchant;
  final double amount;
  final DateTime date;
  final String category;

  const SmallestIncomeInfo({
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
  });

  SmallestIncomeInfo copyWith({
    String? merchant,
    double? amount,
    DateTime? date,
    String? category,
  }) {
    return SmallestIncomeInfo(
      merchant: merchant ?? this.merchant,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SmallestIncomeInfo &&
        other.merchant == merchant &&
        other.amount == amount &&
        other.date == date &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(merchant, amount, date, category);
}

/// Represents income statistics across different time periods
class IncomeStatistics {
  final double totalIncome;
  final double averageIncome;
  final double largestIncome;
  final double smallestIncome;
  final int incomeCount;
  final double averagePerDay;
  final double averagePerWeek;
  final double averagePerMonth;

  const IncomeStatistics({
    required this.totalIncome,
    required this.averageIncome,
    required this.largestIncome,
    required this.smallestIncome,
    required this.incomeCount,
    required this.averagePerDay,
    required this.averagePerWeek,
    required this.averagePerMonth,
  });

  factory IncomeStatistics.empty() {
    return const IncomeStatistics(
      totalIncome: 0.0,
      averageIncome: 0.0,
      largestIncome: 0.0,
      smallestIncome: 0.0,
      incomeCount: 0,
      averagePerDay: 0.0,
      averagePerWeek: 0.0,
      averagePerMonth: 0.0,
    );
  }

  IncomeStatistics copyWith({
    double? totalIncome,
    double? averageIncome,
    double? largestIncome,
    double? smallestIncome,
    int? incomeCount,
    double? averagePerDay,
    double? averagePerWeek,
    double? averagePerMonth,
  }) {
    return IncomeStatistics(
      totalIncome: totalIncome ?? this.totalIncome,
      averageIncome: averageIncome ?? this.averageIncome,
      largestIncome: largestIncome ?? this.largestIncome,
      smallestIncome: smallestIncome ?? this.smallestIncome,
      incomeCount: incomeCount ?? this.incomeCount,
      averagePerDay: averagePerDay ?? this.averagePerDay,
      averagePerWeek: averagePerWeek ?? this.averagePerWeek,
      averagePerMonth: averagePerMonth ?? this.averagePerMonth,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IncomeStatistics &&
        other.totalIncome == totalIncome &&
        other.averageIncome == averageIncome &&
        other.largestIncome == largestIncome &&
        other.smallestIncome == smallestIncome &&
        other.incomeCount == incomeCount &&
        other.averagePerDay == averagePerDay &&
        other.averagePerWeek == averagePerWeek &&
        other.averagePerMonth == averagePerMonth;
  }

  @override
  int get hashCode => Object.hash(
        totalIncome,
        averageIncome,
        largestIncome,
        smallestIncome,
        incomeCount,
        averagePerDay,
        averagePerWeek,
        averagePerMonth,
      );
}

/// Represents period comparison data
class PeriodComparison {
  final double currentPeriodIncome;
  final double previousPeriodIncome;
  final double growthPercentage;
  final bool isIncrease;

  const PeriodComparison({
    required this.currentPeriodIncome,
    required this.previousPeriodIncome,
    required this.growthPercentage,
    required this.isIncrease,
  });

  factory PeriodComparison.empty() {
    return const PeriodComparison(
      currentPeriodIncome: 0.0,
      previousPeriodIncome: 0.0,
      growthPercentage: 0.0,
      isIncrease: false,
    );
  }

  PeriodComparison copyWith({
    double? currentPeriodIncome,
    double? previousPeriodIncome,
    double? growthPercentage,
    bool? isIncrease,
  }) {
    return PeriodComparison(
      currentPeriodIncome: currentPeriodIncome ?? this.currentPeriodIncome,
      previousPeriodIncome: previousPeriodIncome ?? this.previousPeriodIncome,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      isIncrease: isIncrease ?? this.isIncrease,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PeriodComparison &&
        other.currentPeriodIncome == currentPeriodIncome &&
        other.previousPeriodIncome == previousPeriodIncome &&
        other.growthPercentage == growthPercentage &&
        other.isIncrease == isIncrease;
  }

  @override
  int get hashCode => Object.hash(
        currentPeriodIncome,
        previousPeriodIncome,
        growthPercentage,
        isIncrease,
      );
}

/// Represents income data for a specific calendar day
class IncomeCalendarDay {
  final DateTime date;
  final double totalIncome;
  final int incomeCount;

  const IncomeCalendarDay({
    required this.date,
    required this.totalIncome,
    required this.incomeCount,
  });

  IncomeCalendarDay copyWith({
    DateTime? date,
    double? totalIncome,
    int? incomeCount,
  }) {
    return IncomeCalendarDay(
      date: date ?? this.date,
      totalIncome: totalIncome ?? this.totalIncome,
      incomeCount: incomeCount ?? this.incomeCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IncomeCalendarDay &&
        other.date == date &&
        other.totalIncome == totalIncome &&
        other.incomeCount == incomeCount;
  }

  @override
  int get hashCode => Object.hash(date, totalIncome, incomeCount);
}

/// Main income report containing all analytics data
class IncomeReport {
  final double totalIncome;
  final double growthPercentage;
  final double averageIncome;
  final double largestIncome;
  final double smallestIncome;
  final int incomeCount;
  final LargestIncomeInfo? largestIncomeInfo;
  final SmallestIncomeInfo? smallestIncomeInfo;
  final List<IncomePoint> points;
  final List<CategorySlice> categories;
  final List<SourceSlice> sources;
  final IncomeStatistics statistics;
  final PeriodComparison comparison;
  final List<IncomeCalendarDay> calendarData;

  const IncomeReport({
    required this.totalIncome,
    required this.growthPercentage,
    required this.averageIncome,
    required this.largestIncome,
    required this.smallestIncome,
    required this.incomeCount,
    this.largestIncomeInfo,
    this.smallestIncomeInfo,
    required this.points,
    required this.categories,
    required this.sources,
    required this.statistics,
    required this.comparison,
    required this.calendarData,
  });

  bool isEmpty([dynamic _]) => totalIncome == 0.0 && incomeCount == 0;

  factory IncomeReport.empty() {
    return IncomeReport(
      totalIncome: 0.0,
      growthPercentage: 0.0,
      averageIncome: 0.0,
      largestIncome: 0.0,
      smallestIncome: 0.0,
      incomeCount: 0,
      largestIncomeInfo: null,
      smallestIncomeInfo: null,
      points: const [],
      categories: const [],
      sources: const [],
      statistics: IncomeStatistics.empty(),
      comparison: PeriodComparison.empty(),
      calendarData: const [],
    );
  }

  IncomeReport copyWith({
    double? totalIncome,
    double? growthPercentage,
    double? averageIncome,
    double? largestIncome,
    double? smallestIncome,
    int? incomeCount,
    LargestIncomeInfo? largestIncomeInfo,
    SmallestIncomeInfo? smallestIncomeInfo,
    List<IncomePoint>? points,
    List<CategorySlice>? categories,
    List<SourceSlice>? sources,
    IncomeStatistics? statistics,
    PeriodComparison? comparison,
    List<IncomeCalendarDay>? calendarData,
  }) {
    return IncomeReport(
      totalIncome: totalIncome ?? this.totalIncome,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      averageIncome: averageIncome ?? this.averageIncome,
      largestIncome: largestIncome ?? this.largestIncome,
      smallestIncome: smallestIncome ?? this.smallestIncome,
      incomeCount: incomeCount ?? this.incomeCount,
      largestIncomeInfo: largestIncomeInfo ?? this.largestIncomeInfo,
      smallestIncomeInfo: smallestIncomeInfo ?? this.smallestIncomeInfo,
      points: points ?? this.points,
      categories: categories ?? this.categories,
      sources: sources ?? this.sources,
      statistics: statistics ?? this.statistics,
      comparison: comparison ?? this.comparison,
      calendarData: calendarData ?? this.calendarData,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IncomeReport &&
        other.totalIncome == totalIncome &&
        other.growthPercentage == growthPercentage &&
        other.averageIncome == averageIncome &&
        other.largestIncome == largestIncome &&
        other.smallestIncome == smallestIncome &&
        other.incomeCount == incomeCount &&
        other.largestIncomeInfo == largestIncomeInfo &&
        other.smallestIncomeInfo == smallestIncomeInfo &&
        listEquals(other.points, points) &&
        listEquals(other.categories, categories) &&
        listEquals(other.sources, sources) &&
        other.statistics == statistics &&
        other.comparison == comparison &&
        listEquals(other.calendarData, calendarData);
  }

  @override
  int get hashCode => Object.hash(
        totalIncome,
        growthPercentage,
        averageIncome,
        largestIncome,
        smallestIncome,
        incomeCount,
        largestIncomeInfo,
        smallestIncomeInfo,
        Object.hashAll(points),
        Object.hashAll(categories),
        Object.hashAll(sources),
        statistics,
        comparison,
        Object.hashAll(calendarData),
      );
}
