import 'package:fintrack/core/utils/collection_equality.dart';

class AIInsight {
  final String id;
  final String title;
  final String description;
  final String category; // Savings, Budget, Income, Expenses, Cash Flow
  final String severity; // Positive, Warning, Critical, Recommendation, Forecast
  final double confidence; // 0.0 to 1.0
  final DateTime generatedAt;
  final bool dismissed;
  final bool pinned;
  final bool viewed;

  const AIInsight({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.confidence,
    required this.generatedAt,
    this.dismissed = false,
    this.pinned = false,
    this.viewed = false,
  });

  AIInsight copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? severity,
    double? confidence,
    DateTime? generatedAt,
    bool? dismissed,
    bool? pinned,
    bool? viewed,
  }) {
    return AIInsight(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      confidence: confidence ?? this.confidence,
      generatedAt: generatedAt ?? this.generatedAt,
      dismissed: dismissed ?? this.dismissed,
      pinned: pinned ?? this.pinned,
      viewed: viewed ?? this.viewed,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AIInsight &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.category == category &&
        other.severity == severity &&
        other.confidence == confidence &&
        other.generatedAt == generatedAt &&
        other.dismissed == dismissed &&
        other.pinned == pinned &&
        other.viewed == viewed;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        description,
        category,
        severity,
        confidence,
        generatedAt,
        dismissed,
        pinned,
        viewed,
      );
}

class AIForecast {
  final double remainingMonthExpenses;
  final double expectedSavings;
  final double budgetCompletionRate;
  final double projectedCashFlow;

  const AIForecast({
    required this.remainingMonthExpenses,
    required this.expectedSavings,
    required this.budgetCompletionRate,
    required this.projectedCashFlow,
  });

  factory AIForecast.zero() => const AIForecast(
        remainingMonthExpenses: 0.0,
        expectedSavings: 0.0,
        budgetCompletionRate: 0.0,
        projectedCashFlow: 0.0,
      );

  AIForecast copyWith({
    double? remainingMonthExpenses,
    double? expectedSavings,
    double? budgetCompletionRate,
    double? projectedCashFlow,
  }) {
    return AIForecast(
      remainingMonthExpenses: remainingMonthExpenses ?? this.remainingMonthExpenses,
      expectedSavings: expectedSavings ?? this.expectedSavings,
      budgetCompletionRate: budgetCompletionRate ?? this.budgetCompletionRate,
      projectedCashFlow: projectedCashFlow ?? this.projectedCashFlow,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AIForecast &&
        other.remainingMonthExpenses == remainingMonthExpenses &&
        other.expectedSavings == expectedSavings &&
        other.budgetCompletionRate == budgetCompletionRate &&
        other.projectedCashFlow == projectedCashFlow;
  }

  @override
  int get hashCode => Object.hash(
        remainingMonthExpenses,
        expectedSavings,
        budgetCompletionRate,
        projectedCashFlow,
      );
}

class AISpendingPattern {
  final String name;
  final String description;
  final String frequency;
  final double averageAmount;
  final String category;

  const AISpendingPattern({
    required this.name,
    required this.description,
    required this.frequency,
    required this.averageAmount,
    required this.category,
  });

  AISpendingPattern copyWith({
    String? name,
    String? description,
    String? frequency,
    double? averageAmount,
    String? category,
  }) {
    return AISpendingPattern(
      name: name ?? this.name,
      description: description ?? this.description,
      frequency: frequency ?? this.frequency,
      averageAmount: averageAmount ?? this.averageAmount,
      category: category ?? this.category,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AISpendingPattern &&
        other.name == name &&
        other.description == description &&
        other.frequency == frequency &&
        other.averageAmount == averageAmount &&
        other.category == category;
  }

  @override
  int get hashCode => Object.hash(name, description, frequency, averageAmount, category);
}

class AIInsightsReport {
  final List<AIInsight> currentInsights;
  final AIForecast forecast;
  final List<AISpendingPattern> detectedPatterns;
  final bool isEmpty;

  const AIInsightsReport({
    required this.currentInsights,
    required this.forecast,
    required this.detectedPatterns,
    this.isEmpty = false,
  });

  factory AIInsightsReport.empty() => AIInsightsReport(
        currentInsights: const [],
        forecast: AIForecast.zero(),
        detectedPatterns: const [],
        isEmpty: true,
      );

  AIInsightsReport copyWith({
    List<AIInsight>? currentInsights,
    AIForecast? forecast,
    List<AISpendingPattern>? detectedPatterns,
    bool? isEmpty,
  }) {
    return AIInsightsReport(
      currentInsights: currentInsights ?? this.currentInsights,
      forecast: forecast ?? this.forecast,
      detectedPatterns: detectedPatterns ?? this.detectedPatterns,
      isEmpty: isEmpty ?? this.isEmpty,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AIInsightsReport &&
        listEquals(other.currentInsights, currentInsights) &&
        other.forecast == forecast &&
        listEquals(other.detectedPatterns, detectedPatterns) &&
        other.isEmpty == isEmpty;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(currentInsights),
        forecast,
        Object.hashAll(detectedPatterns),
        isEmpty,
      );
}
