import 'package:fintrack/core/utils/collection_equality.dart';

class HealthBreakdown {
  final double savingsScore;
  final double budgetScore;
  final double cashFlowScore;
  final double expenseScore;
  final double incomeScore;
  final double consistencyScore;

  const HealthBreakdown({
    required this.savingsScore,
    required this.budgetScore,
    required this.cashFlowScore,
    required this.expenseScore,
    required this.incomeScore,
    required this.consistencyScore,
  });

  factory HealthBreakdown.zero() => const HealthBreakdown(
        savingsScore: 0.0,
        budgetScore: 0.0,
        cashFlowScore: 0.0,
        expenseScore: 0.0,
        incomeScore: 0.0,
        consistencyScore: 0.0,
      );

  HealthBreakdown copyWith({
    double? savingsScore,
    double? budgetScore,
    double? cashFlowScore,
    double? expenseScore,
    double? incomeScore,
    double? consistencyScore,
  }) {
    return HealthBreakdown(
      savingsScore: savingsScore ?? this.savingsScore,
      budgetScore: budgetScore ?? this.budgetScore,
      cashFlowScore: cashFlowScore ?? this.cashFlowScore,
      expenseScore: expenseScore ?? this.expenseScore,
      incomeScore: incomeScore ?? this.incomeScore,
      consistencyScore: consistencyScore ?? this.consistencyScore,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HealthBreakdown &&
        other.savingsScore == savingsScore &&
        other.budgetScore == budgetScore &&
        other.cashFlowScore == cashFlowScore &&
        other.expenseScore == expenseScore &&
        other.incomeScore == incomeScore &&
        other.consistencyScore == consistencyScore;
  }

  @override
  int get hashCode => Object.hash(
        savingsScore,
        budgetScore,
        cashFlowScore,
        expenseScore,
        incomeScore,
        consistencyScore,
      );
}

class HistoricalHealthScore {
  final DateTime date;
  final double overallScore;
  final double savingsScore;
  final double budgetScore;
  final double cashFlowScore;
  final double expenseScore;
  final double incomeScore;
  final double consistencyScore;

  const HistoricalHealthScore({
    required this.date,
    required this.overallScore,
    required this.savingsScore,
    required this.budgetScore,
    required this.cashFlowScore,
    required this.expenseScore,
    required this.incomeScore,
    required this.consistencyScore,
  });

  HistoricalHealthScore copyWith({
    DateTime? date,
    double? overallScore,
    double? savingsScore,
    double? budgetScore,
    double? cashFlowScore,
    double? expenseScore,
    double? incomeScore,
    double? consistencyScore,
  }) {
    return HistoricalHealthScore(
      date: date ?? this.date,
      overallScore: overallScore ?? this.overallScore,
      savingsScore: savingsScore ?? this.savingsScore,
      budgetScore: budgetScore ?? this.budgetScore,
      cashFlowScore: cashFlowScore ?? this.cashFlowScore,
      expenseScore: expenseScore ?? this.expenseScore,
      incomeScore: incomeScore ?? this.incomeScore,
      consistencyScore: consistencyScore ?? this.consistencyScore,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HistoricalHealthScore &&
        other.date == date &&
        other.overallScore == overallScore &&
        other.savingsScore == savingsScore &&
        other.budgetScore == budgetScore &&
        other.cashFlowScore == cashFlowScore &&
        other.expenseScore == expenseScore &&
        other.incomeScore == incomeScore &&
        other.consistencyScore == consistencyScore;
  }

  @override
  int get hashCode => Object.hash(
        date,
        overallScore,
        savingsScore,
        budgetScore,
        cashFlowScore,
        expenseScore,
        incomeScore,
        consistencyScore,
      );
}

class FinancialHealthReport {
  final double overallScore;
  final String rating; // Critical, Poor, Average, Good, Excellent
  final String ratingDescription;
  final String improvementAdvice;
  final HealthBreakdown breakdown;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> recommendations;
  final List<HistoricalHealthScore> historicalScores;
  final bool isEmpty;

  const FinancialHealthReport({
    required this.overallScore,
    required this.rating,
    required this.ratingDescription,
    required this.improvementAdvice,
    required this.breakdown,
    required this.strengths,
    required this.weaknesses,
    required this.recommendations,
    required this.historicalScores,
    this.isEmpty = false,
  });

  factory FinancialHealthReport.empty() => FinancialHealthReport(
        overallScore: 0.0,
        rating: 'Critical',
        ratingDescription: 'Not enough financial data to evaluate health.',
        improvementAdvice: 'Add transactions and budgets to begin tracking.',
        breakdown: HealthBreakdown.zero(),
        strengths: const [],
        weaknesses: const [],
        recommendations: const [],
        historicalScores: const [],
        isEmpty: true,
      );

  FinancialHealthReport copyWith({
    double? overallScore,
    String? rating,
    String? ratingDescription,
    String? improvementAdvice,
    HealthBreakdown? breakdown,
    List<String>? strengths,
    List<String>? weaknesses,
    List<String>? recommendations,
    List<HistoricalHealthScore>? historicalScores,
    bool? isEmpty,
  }) {
    return FinancialHealthReport(
      overallScore: overallScore ?? this.overallScore,
      rating: rating ?? this.rating,
      ratingDescription: ratingDescription ?? this.ratingDescription,
      improvementAdvice: improvementAdvice ?? this.improvementAdvice,
      breakdown: breakdown ?? this.breakdown,
      strengths: strengths ?? this.strengths,
      weaknesses: weaknesses ?? this.weaknesses,
      recommendations: recommendations ?? this.recommendations,
      historicalScores: historicalScores ?? this.historicalScores,
      isEmpty: isEmpty ?? this.isEmpty,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FinancialHealthReport &&
        other.overallScore == overallScore &&
        other.rating == rating &&
        other.ratingDescription == ratingDescription &&
        other.improvementAdvice == improvementAdvice &&
        other.breakdown == breakdown &&
        listEquals(other.strengths, strengths) &&
        listEquals(other.weaknesses, weaknesses) &&
        listEquals(other.recommendations, recommendations) &&
        listEquals(other.historicalScores, historicalScores) &&
        other.isEmpty == isEmpty;
  }

  @override
  int get hashCode => Object.hash(
        overallScore,
        rating,
        ratingDescription,
        improvementAdvice,
        breakdown,
        Object.hashAll(strengths),
        Object.hashAll(weaknesses),
        Object.hashAll(recommendations),
        Object.hashAll(historicalScores),
        isEmpty,
      );
}
