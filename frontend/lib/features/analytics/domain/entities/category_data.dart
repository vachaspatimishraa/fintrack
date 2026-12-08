import 'package:fintrack/core/utils/collection_equality.dart';

/// Single category data point for chart.
class CategoryPoint {
  final String categoryName;
  final double amount;
  final double percentage;
  final int transactionCount;
  final String categoryColor;
  final String categoryIcon;

  const CategoryPoint({
    required this.categoryName,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
    required this.categoryColor,
    required this.categoryIcon,
  });

  CategoryPoint copyWith({
    String? categoryName,
    double? amount,
    double? percentage,
    int? transactionCount,
    String? categoryColor,
    String? categoryIcon,
  }) {
    return CategoryPoint(
      categoryName: categoryName ?? this.categoryName,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      transactionCount: transactionCount ?? this.transactionCount,
      categoryColor: categoryColor ?? this.categoryColor,
      categoryIcon: categoryIcon ?? this.categoryIcon,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryPoint &&
        other.categoryName == categoryName &&
        other.amount == amount &&
        other.percentage == percentage &&
        other.transactionCount == transactionCount &&
        other.categoryColor == categoryColor &&
        other.categoryIcon == categoryIcon;
  }

  @override
  int get hashCode => Object.hash(
        categoryName,
        amount,
        percentage,
        transactionCount,
        categoryColor,
        categoryIcon,
      );
}

/// Category ranking with position.
class CategoryRanking {
  final String categoryName;
  final double amount;
  final double percentage;
  final int rank;
  final int transactionCount;
  final String categoryColor;
  final String categoryIcon;
  final double averageAmount;

  const CategoryRanking({
    required this.categoryName,
    required this.amount,
    required this.percentage,
    required this.rank,
    required this.transactionCount,
    required this.categoryColor,
    required this.categoryIcon,
    required this.averageAmount,
  });

  CategoryRanking copyWith({
    String? categoryName,
    double? amount,
    double? percentage,
    int? rank,
    int? transactionCount,
    String? categoryColor,
    String? categoryIcon,
    double? averageAmount,
  }) {
    return CategoryRanking(
      categoryName: categoryName ?? this.categoryName,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      rank: rank ?? this.rank,
      transactionCount: transactionCount ?? this.transactionCount,
      categoryColor: categoryColor ?? this.categoryColor,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      averageAmount: averageAmount ?? this.averageAmount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryRanking &&
        other.categoryName == categoryName &&
        other.amount == amount &&
        other.percentage == percentage &&
        other.rank == rank &&
        other.transactionCount == transactionCount &&
        other.categoryColor == categoryColor &&
        other.categoryIcon == categoryIcon &&
        other.averageAmount == averageAmount;
  }

  @override
  int get hashCode => Object.hash(
        categoryName,
        amount,
        percentage,
        rank,
        transactionCount,
        categoryColor,
        categoryIcon,
        averageAmount,
      );
}

/// Category trend over time.
class CategoryTrend {
  final DateTime date;
  final String categoryName;
  final double amount;
  final int transactionCount;

  const CategoryTrend({
    required this.date,
    required this.categoryName,
    required this.amount,
    required this.transactionCount,
  });

  CategoryTrend copyWith({
    DateTime? date,
    String? categoryName,
    double? amount,
    int? transactionCount,
  }) {
    return CategoryTrend(
      date: date ?? this.date,
      categoryName: categoryName ?? this.categoryName,
      amount: amount ?? this.amount,
      transactionCount: transactionCount ?? this.transactionCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryTrend &&
        other.date == date &&
        other.categoryName == categoryName &&
        other.amount == amount &&
        other.transactionCount == transactionCount;
  }

  @override
  int get hashCode => Object.hash(date, categoryName, amount, transactionCount);
}

/// Category comparison between periods.
class CategoryPeriodComparison {
  final String categoryName;
  final double currentAmount;
  final double previousAmount;
  final double growthPercentage;
  final bool isIncrease;

  const CategoryPeriodComparison({
    required this.categoryName,
    required this.currentAmount,
    required this.previousAmount,
    required this.growthPercentage,
    required this.isIncrease,
  });

  CategoryPeriodComparison copyWith({
    String? categoryName,
    double? currentAmount,
    double? previousAmount,
    double? growthPercentage,
    bool? isIncrease,
  }) {
    return CategoryPeriodComparison(
      categoryName: categoryName ?? this.categoryName,
      currentAmount: currentAmount ?? this.currentAmount,
      previousAmount: previousAmount ?? this.previousAmount,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      isIncrease: isIncrease ?? this.isIncrease,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryPeriodComparison &&
        other.categoryName == categoryName &&
        other.currentAmount == currentAmount &&
        other.previousAmount == previousAmount &&
        other.growthPercentage == growthPercentage &&
        other.isIncrease == isIncrease;
  }

  @override
  int get hashCode => Object.hash(
        categoryName,
        currentAmount,
        previousAmount,
        growthPercentage,
        isIncrease,
      );
}

/// Detailed category statistics.
class CategoryStatistics {
  final String categoryName;
  final double totalAmount;
  final double averageAmount;
  final double largestAmount;
  final double smallestAmount;
  final int transactionCount;
  final int averagePerDay;
  final int averagePerWeek;
  final int averagePerMonth;
  final String categoryColor;
  final String categoryIcon;

  const CategoryStatistics({
    required this.categoryName,
    required this.totalAmount,
    required this.averageAmount,
    required this.largestAmount,
    required this.smallestAmount,
    required this.transactionCount,
    required this.averagePerDay,
    required this.averagePerWeek,
    required this.averagePerMonth,
    required this.categoryColor,
    required this.categoryIcon,
  });

  CategoryStatistics copyWith({
    String? categoryName,
    double? totalAmount,
    double? averageAmount,
    double? largestAmount,
    double? smallestAmount,
    int? transactionCount,
    int? averagePerDay,
    int? averagePerWeek,
    int? averagePerMonth,
    String? categoryColor,
    String? categoryIcon,
  }) {
    return CategoryStatistics(
      categoryName: categoryName ?? this.categoryName,
      totalAmount: totalAmount ?? this.totalAmount,
      averageAmount: averageAmount ?? this.averageAmount,
      largestAmount: largestAmount ?? this.largestAmount,
      smallestAmount: smallestAmount ?? this.smallestAmount,
      transactionCount: transactionCount ?? this.transactionCount,
      averagePerDay: averagePerDay ?? this.averagePerDay,
      averagePerWeek: averagePerWeek ?? this.averagePerWeek,
      averagePerMonth: averagePerMonth ?? this.averagePerMonth,
      categoryColor: categoryColor ?? this.categoryColor,
      categoryIcon: categoryIcon ?? this.categoryIcon,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryStatistics &&
        other.categoryName == categoryName &&
        other.totalAmount == totalAmount &&
        other.averageAmount == averageAmount &&
        other.largestAmount == largestAmount &&
        other.smallestAmount == smallestAmount &&
        other.transactionCount == transactionCount &&
        other.averagePerDay == averagePerDay &&
        other.averagePerWeek == averagePerWeek &&
        other.averagePerMonth == averagePerMonth &&
        other.categoryColor == categoryColor &&
        other.categoryIcon == categoryIcon;
  }

  @override
  int get hashCode => Object.hash(
        categoryName,
        totalAmount,
        averageAmount,
        largestAmount,
        smallestAmount,
        transactionCount,
        averagePerDay,
        averagePerWeek,
        averagePerMonth,
        categoryColor,
        categoryIcon,
      );
}

/// Detailed category information.
class CategoryDetails {
  final String categoryName;
  final double totalAmount;
  final double averageAmount;
  final double largestAmount;
  final double smallestAmount;
  final int transactionCount;
  final String categoryColor;
  final String categoryIcon;
  final List<CategoryTrend> trends;
  final List<CategoryPeriodComparison> monthlyComparisons;

  const CategoryDetails({
    required this.categoryName,
    required this.totalAmount,
    required this.averageAmount,
    required this.largestAmount,
    required this.smallestAmount,
    required this.transactionCount,
    required this.categoryColor,
    required this.categoryIcon,
    required this.trends,
    required this.monthlyComparisons,
  });

  CategoryDetails copyWith({
    String? categoryName,
    double? totalAmount,
    double? averageAmount,
    double? largestAmount,
    double? smallestAmount,
    int? transactionCount,
    String? categoryColor,
    String? categoryIcon,
    List<CategoryTrend>? trends,
    List<CategoryPeriodComparison>? monthlyComparisons,
  }) {
    return CategoryDetails(
      categoryName: categoryName ?? this.categoryName,
      totalAmount: totalAmount ?? this.totalAmount,
      averageAmount: averageAmount ?? this.averageAmount,
      largestAmount: largestAmount ?? this.largestAmount,
      smallestAmount: smallestAmount ?? this.smallestAmount,
      transactionCount: transactionCount ?? this.transactionCount,
      categoryColor: categoryColor ?? this.categoryColor,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      trends: trends ?? this.trends,
      monthlyComparisons: monthlyComparisons ?? this.monthlyComparisons,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryDetails &&
        other.categoryName == categoryName &&
        other.totalAmount == totalAmount &&
        other.averageAmount == averageAmount &&
        other.largestAmount == largestAmount &&
        other.smallestAmount == smallestAmount &&
        other.transactionCount == transactionCount &&
        other.categoryColor == categoryColor &&
        other.categoryIcon == categoryIcon &&
        listEquals(other.trends, trends) &&
        listEquals(other.monthlyComparisons, monthlyComparisons);
  }

  @override
  int get hashCode => Object.hash(
        categoryName,
        totalAmount,
        averageAmount,
        largestAmount,
        smallestAmount,
        transactionCount,
        categoryColor,
        categoryIcon,
        Object.hashAll(trends),
        Object.hashAll(monthlyComparisons),
      );
}

/// Master category analytics report.
class CategoryAnalyticsReport {
  final double totalAmount;
  final int categoryCount;
  final List<CategoryRanking> rankings;
  final List<CategoryRanking> expenseCategories;
  final List<CategoryRanking> incomeCategories;
  final List<CategoryPeriodComparison> comparisons;
  final CategoryRanking? topSpendingCategory;
  final CategoryRanking? leastSpendingCategory;
  final CategoryRanking? mostFrequentCategory;

  const CategoryAnalyticsReport({
    required this.totalAmount,
    required this.categoryCount,
    required this.rankings,
    required this.expenseCategories,
    required this.incomeCategories,
    required this.comparisons,
    required this.topSpendingCategory,
    required this.leastSpendingCategory,
    required this.mostFrequentCategory,
  });

  factory CategoryAnalyticsReport.empty() => const CategoryAnalyticsReport(
        totalAmount: 0,
        categoryCount: 0,
        rankings: [],
        expenseCategories: [],
        incomeCategories: [],
        comparisons: [],
        topSpendingCategory: null,
        leastSpendingCategory: null,
        mostFrequentCategory: null,
      );

  bool get isEmpty => categoryCount == 0;

  CategoryAnalyticsReport copyWith({
    double? totalAmount,
    int? categoryCount,
    List<CategoryRanking>? rankings,
    List<CategoryRanking>? expenseCategories,
    List<CategoryRanking>? incomeCategories,
    List<CategoryPeriodComparison>? comparisons,
    CategoryRanking? topSpendingCategory,
    CategoryRanking? leastSpendingCategory,
    CategoryRanking? mostFrequentCategory,
  }) {
    return CategoryAnalyticsReport(
      totalAmount: totalAmount ?? this.totalAmount,
      categoryCount: categoryCount ?? this.categoryCount,
      rankings: rankings ?? this.rankings,
      expenseCategories: expenseCategories ?? this.expenseCategories,
      incomeCategories: incomeCategories ?? this.incomeCategories,
      comparisons: comparisons ?? this.comparisons,
      topSpendingCategory: topSpendingCategory ?? this.topSpendingCategory,
      leastSpendingCategory: leastSpendingCategory ?? this.leastSpendingCategory,
      mostFrequentCategory: mostFrequentCategory ?? this.mostFrequentCategory,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryAnalyticsReport &&
        other.totalAmount == totalAmount &&
        other.categoryCount == categoryCount &&
        listEquals(other.rankings, rankings) &&
        listEquals(other.expenseCategories, expenseCategories) &&
        listEquals(other.incomeCategories, incomeCategories) &&
        listEquals(other.comparisons, comparisons) &&
        other.topSpendingCategory == topSpendingCategory &&
        other.leastSpendingCategory == leastSpendingCategory &&
        other.mostFrequentCategory == mostFrequentCategory;
  }

  @override
  int get hashCode => Object.hash(
        totalAmount,
        categoryCount,
        Object.hashAll(rankings),
        Object.hashAll(expenseCategories),
        Object.hashAll(incomeCategories),
        Object.hashAll(comparisons),
        topSpendingCategory,
        leastSpendingCategory,
        mostFrequentCategory,
      );
}
