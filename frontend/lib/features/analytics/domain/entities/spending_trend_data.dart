import 'package:fintrack/core/utils/collection_equality.dart';

enum TrendDirection { increasing, stable, declining }

enum TrendGranularity { daily, weekly, monthly, yearly }

class SpendingTrendPoint {
  final DateTime periodStart;
  final DateTime periodEnd;
  final double amount;
  final double previousAmount;
  final double difference;
  final double growthPercentage;
  final double movingAverage;
  final int transactionCount;
  final TrendDirection direction;

  const SpendingTrendPoint({
    required this.periodStart,
    required this.periodEnd,
    required this.amount,
    required this.previousAmount,
    required this.difference,
    required this.growthPercentage,
    required this.movingAverage,
    required this.transactionCount,
    required this.direction,
  });

  SpendingTrendPoint copyWith({
    DateTime? periodStart,
    DateTime? periodEnd,
    double? amount,
    double? previousAmount,
    double? difference,
    double? growthPercentage,
    double? movingAverage,
    int? transactionCount,
    TrendDirection? direction,
  }) {
    return SpendingTrendPoint(
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      amount: amount ?? this.amount,
      previousAmount: previousAmount ?? this.previousAmount,
      difference: difference ?? this.difference,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      movingAverage: movingAverage ?? this.movingAverage,
      transactionCount: transactionCount ?? this.transactionCount,
      direction: direction ?? this.direction,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpendingTrendPoint &&
        other.periodStart == periodStart &&
        other.periodEnd == periodEnd &&
        other.amount == amount &&
        other.previousAmount == previousAmount &&
        other.difference == difference &&
        other.growthPercentage == growthPercentage &&
        other.movingAverage == movingAverage &&
        other.transactionCount == transactionCount &&
        other.direction == direction;
  }

  @override
  int get hashCode => Object.hash(
        periodStart,
        periodEnd,
        amount,
        previousAmount,
        difference,
        growthPercentage,
        movingAverage,
        transactionCount,
        direction,
      );
}

class TrendSummary {
  final double currentSpending;
  final double previousSpending;
  final double growthPercentage;
  final double velocity;
  final double momentum;
  final double confidence;
  final TrendDirection direction;
  final String description;

  const TrendSummary({
    required this.currentSpending,
    required this.previousSpending,
    required this.growthPercentage,
    required this.velocity,
    required this.momentum,
    required this.confidence,
    required this.direction,
    required this.description,
  });

  factory TrendSummary.empty() => const TrendSummary(
        currentSpending: 0,
        previousSpending: 0,
        growthPercentage: 0,
        velocity: 0,
        momentum: 0,
        confidence: 0,
        direction: TrendDirection.stable,
        description: 'No spending trend available',
      );

  TrendSummary copyWith({
    double? currentSpending,
    double? previousSpending,
    double? growthPercentage,
    double? velocity,
    double? momentum,
    double? confidence,
    TrendDirection? direction,
    String? description,
  }) {
    return TrendSummary(
      currentSpending: currentSpending ?? this.currentSpending,
      previousSpending: previousSpending ?? this.previousSpending,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      velocity: velocity ?? this.velocity,
      momentum: momentum ?? this.momentum,
      confidence: confidence ?? this.confidence,
      direction: direction ?? this.direction,
      description: description ?? this.description,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TrendSummary &&
        other.currentSpending == currentSpending &&
        other.previousSpending == previousSpending &&
        other.growthPercentage == growthPercentage &&
        other.velocity == velocity &&
        other.momentum == momentum &&
        other.confidence == confidence &&
        other.direction == direction &&
        other.description == description;
  }

  @override
  int get hashCode => Object.hash(
        currentSpending,
        previousSpending,
        growthPercentage,
        velocity,
        momentum,
        confidence,
        direction,
        description,
      );
}

class SpendingPeriodInsight {
  final String label;
  final DateTime periodStart;
  final DateTime periodEnd;
  final double amount;
  final int transactionCount;

  const SpendingPeriodInsight({
    required this.label,
    required this.periodStart,
    required this.periodEnd,
    required this.amount,
    required this.transactionCount,
  });

  SpendingPeriodInsight copyWith({
    String? label,
    DateTime? periodStart,
    DateTime? periodEnd,
    double? amount,
    int? transactionCount,
  }) {
    return SpendingPeriodInsight(
      label: label ?? this.label,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      amount: amount ?? this.amount,
      transactionCount: transactionCount ?? this.transactionCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpendingPeriodInsight &&
        other.label == label &&
        other.periodStart == periodStart &&
        other.periodEnd == periodEnd &&
        other.amount == amount &&
        other.transactionCount == transactionCount;
  }

  @override
  int get hashCode => Object.hash(label, periodStart, periodEnd, amount, transactionCount);
}

class TrendComparison {
  final String label;
  final double currentAmount;
  final double previousAmount;
  final double difference;
  final double growthPercentage;
  final TrendDirection direction;

  const TrendComparison({
    required this.label,
    required this.currentAmount,
    required this.previousAmount,
    required this.difference,
    required this.growthPercentage,
    required this.direction,
  });

  TrendComparison copyWith({
    String? label,
    double? currentAmount,
    double? previousAmount,
    double? difference,
    double? growthPercentage,
    TrendDirection? direction,
  }) {
    return TrendComparison(
      label: label ?? this.label,
      currentAmount: currentAmount ?? this.currentAmount,
      previousAmount: previousAmount ?? this.previousAmount,
      difference: difference ?? this.difference,
      growthPercentage: growthPercentage ?? this.growthPercentage,
      direction: direction ?? this.direction,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TrendComparison &&
        other.label == label &&
        other.currentAmount == currentAmount &&
        other.previousAmount == previousAmount &&
        other.difference == difference &&
        other.growthPercentage == growthPercentage &&
        other.direction == direction;
  }

  @override
  int get hashCode => Object.hash(label, currentAmount, previousAmount, difference, growthPercentage, direction);
}

class SpendingForecast {
  final DateTime periodStart;
  final DateTime periodEnd;
  final double expectedSpending;
  final double confidenceScore;
  final TrendDirection direction;

  const SpendingForecast({
    required this.periodStart,
    required this.periodEnd,
    required this.expectedSpending,
    required this.confidenceScore,
    required this.direction,
  });

  factory SpendingForecast.empty() {
    final now = DateTime.now();
    return SpendingForecast(
      periodStart: now,
      periodEnd: now,
      expectedSpending: 0,
      confidenceScore: 0,
      direction: TrendDirection.stable,
    );
  }

  SpendingForecast copyWith({
    DateTime? periodStart,
    DateTime? periodEnd,
    double? expectedSpending,
    double? confidenceScore,
    TrendDirection? direction,
  }) {
    return SpendingForecast(
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      expectedSpending: expectedSpending ?? this.expectedSpending,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      direction: direction ?? this.direction,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpendingForecast &&
        other.periodStart == periodStart &&
        other.periodEnd == periodEnd &&
        other.expectedSpending == expectedSpending &&
        other.confidenceScore == confidenceScore &&
        other.direction == direction;
  }

  @override
  int get hashCode => Object.hash(periodStart, periodEnd, expectedSpending, confidenceScore, direction);
}

class SpendingHabitIndicators {
  final bool regularSpending;
  final bool impulseSpending;
  final bool weekendPeaks;
  final bool salaryDaySpending;
  final bool subscriptionPatterns;
  final List<String> recommendations;

  const SpendingHabitIndicators({
    required this.regularSpending,
    required this.impulseSpending,
    required this.weekendPeaks,
    required this.salaryDaySpending,
    required this.subscriptionPatterns,
    required this.recommendations,
  });

  factory SpendingHabitIndicators.empty() => const SpendingHabitIndicators(
        regularSpending: false,
        impulseSpending: false,
        weekendPeaks: false,
        salaryDaySpending: false,
        subscriptionPatterns: false,
        recommendations: [],
      );

  SpendingHabitIndicators copyWith({
    bool? regularSpending,
    bool? impulseSpending,
    bool? weekendPeaks,
    bool? salaryDaySpending,
    bool? subscriptionPatterns,
    List<String>? recommendations,
  }) {
    return SpendingHabitIndicators(
      regularSpending: regularSpending ?? this.regularSpending,
      impulseSpending: impulseSpending ?? this.impulseSpending,
      weekendPeaks: weekendPeaks ?? this.weekendPeaks,
      salaryDaySpending: salaryDaySpending ?? this.salaryDaySpending,
      subscriptionPatterns: subscriptionPatterns ?? this.subscriptionPatterns,
      recommendations: recommendations ?? this.recommendations,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpendingHabitIndicators &&
        other.regularSpending == regularSpending &&
        other.impulseSpending == impulseSpending &&
        other.weekendPeaks == weekendPeaks &&
        other.salaryDaySpending == salaryDaySpending &&
        other.subscriptionPatterns == subscriptionPatterns &&
        listEquals(other.recommendations, recommendations);
  }

  @override
  int get hashCode => Object.hash(
        regularSpending,
        impulseSpending,
        weekendPeaks,
        salaryDaySpending,
        subscriptionPatterns,
        Object.hashAll(recommendations),
      );
}

class SpendingTrendReport {
  final double totalSpending;
  final int transactionCount;
  final TrendGranularity granularity;
  final TrendSummary summary;
  final List<SpendingTrendPoint> points;
  final List<SpendingPeriodInsight> peakPeriods;
  final List<SpendingPeriodInsight> lowPeriods;
  final List<TrendComparison> comparisons;
  final SpendingForecast forecast;
  final SpendingHabitIndicators habits;

  const SpendingTrendReport({
    required this.totalSpending,
    required this.transactionCount,
    required this.granularity,
    required this.summary,
    required this.points,
    required this.peakPeriods,
    required this.lowPeriods,
    required this.comparisons,
    required this.forecast,
    required this.habits,
  });

  factory SpendingTrendReport.empty({
    TrendGranularity granularity = TrendGranularity.daily,
  }) =>
      SpendingTrendReport(
        totalSpending: 0,
        transactionCount: 0,
        granularity: granularity,
        summary: TrendSummary.empty(),
        points: const [],
        peakPeriods: const [],
        lowPeriods: const [],
        comparisons: const [],
        forecast: SpendingForecast.empty(),
        habits: SpendingHabitIndicators.empty(),
      );

  bool get isEmpty => transactionCount == 0 || points.isEmpty;

  SpendingTrendReport copyWith({
    double? totalSpending,
    int? transactionCount,
    TrendGranularity? granularity,
    TrendSummary? summary,
    List<SpendingTrendPoint>? points,
    List<SpendingPeriodInsight>? peakPeriods,
    List<SpendingPeriodInsight>? lowPeriods,
    List<TrendComparison>? comparisons,
    SpendingForecast? forecast,
    SpendingHabitIndicators? habits,
  }) {
    return SpendingTrendReport(
      totalSpending: totalSpending ?? this.totalSpending,
      transactionCount: transactionCount ?? this.transactionCount,
      granularity: granularity ?? this.granularity,
      summary: summary ?? this.summary,
      points: points ?? this.points,
      peakPeriods: peakPeriods ?? this.peakPeriods,
      lowPeriods: lowPeriods ?? this.lowPeriods,
      comparisons: comparisons ?? this.comparisons,
      forecast: forecast ?? this.forecast,
      habits: habits ?? this.habits,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpendingTrendReport &&
        other.totalSpending == totalSpending &&
        other.transactionCount == transactionCount &&
        other.granularity == granularity &&
        other.summary == summary &&
        listEquals(other.points, points) &&
        listEquals(other.peakPeriods, peakPeriods) &&
        listEquals(other.lowPeriods, lowPeriods) &&
        listEquals(other.comparisons, comparisons) &&
        other.forecast == forecast &&
        other.habits == habits;
  }

  @override
  int get hashCode => Object.hash(
        totalSpending,
        transactionCount,
        granularity,
        summary,
        Object.hashAll(points),
        Object.hashAll(peakPeriods),
        Object.hashAll(lowPeriods),
        Object.hashAll(comparisons),
        forecast,
        habits,
      );
}
