class BudgetAnalytics {
  final double currentMonthBudget;
  final double currentMonthSpent;
  final double remainingBudget;
  final double utilizationPercentage;
  final double averageDailySpending;
  final double remainingDailyLimit;
  final double monthlySavings;
  final double overspentAmount;
  final double forecastedSpending;
  final double budgetEfficiencyScore; // 0-100
  final String healthStatus; // Excellent, Good, Average, Poor, Critical
  final double successRate;

  const BudgetAnalytics({
    required this.currentMonthBudget,
    required this.currentMonthSpent,
    required this.remainingBudget,
    required this.utilizationPercentage,
    required this.averageDailySpending,
    required this.remainingDailyLimit,
    required this.monthlySavings,
    required this.overspentAmount,
    required this.forecastedSpending,
    required this.budgetEfficiencyScore,
    required this.healthStatus,
    required this.successRate,
  });

  BudgetAnalytics copyWith({
    double? currentMonthBudget,
    double? currentMonthSpent,
    double? remainingBudget,
    double? utilizationPercentage,
    double? averageDailySpending,
    double? remainingDailyLimit,
    double? monthlySavings,
    double? overspentAmount,
    double? forecastedSpending,
    double? budgetEfficiencyScore,
    String? healthStatus,
    double? successRate,
  }) {
    return BudgetAnalytics(
      currentMonthBudget: currentMonthBudget ?? this.currentMonthBudget,
      currentMonthSpent: currentMonthSpent ?? this.currentMonthSpent,
      remainingBudget: remainingBudget ?? this.remainingBudget,
      utilizationPercentage: utilizationPercentage ?? this.utilizationPercentage,
      averageDailySpending: averageDailySpending ?? this.averageDailySpending,
      remainingDailyLimit: remainingDailyLimit ?? this.remainingDailyLimit,
      monthlySavings: monthlySavings ?? this.monthlySavings,
      overspentAmount: overspentAmount ?? this.overspentAmount,
      forecastedSpending: forecastedSpending ?? this.forecastedSpending,
      budgetEfficiencyScore: budgetEfficiencyScore ?? this.budgetEfficiencyScore,
      healthStatus: healthStatus ?? this.healthStatus,
      successRate: successRate ?? this.successRate,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetAnalytics &&
        other.currentMonthBudget == currentMonthBudget &&
        other.currentMonthSpent == currentMonthSpent &&
        other.remainingBudget == remainingBudget &&
        other.utilizationPercentage == utilizationPercentage &&
        other.averageDailySpending == averageDailySpending &&
        other.remainingDailyLimit == remainingDailyLimit &&
        other.monthlySavings == monthlySavings &&
        other.overspentAmount == overspentAmount &&
        other.forecastedSpending == forecastedSpending &&
        other.budgetEfficiencyScore == budgetEfficiencyScore &&
        other.healthStatus == healthStatus &&
        other.successRate == successRate;
  }

  @override
  int get hashCode => Object.hash(
        currentMonthBudget,
        currentMonthSpent,
        remainingBudget,
        utilizationPercentage,
        averageDailySpending,
        remainingDailyLimit,
        monthlySavings,
        overspentAmount,
        forecastedSpending,
        budgetEfficiencyScore,
        healthStatus,
        successRate,
      );
}
