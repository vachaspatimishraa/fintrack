class BudgetStatistics {
  final double totalBudget;
  final double totalSpent;
  final double remaining;
  final double overallProgress;
  final int activeBudgets;
  final int completedBudgets;
  final int exceededBudgets;
  final double averageBudget;
  final double averageSpending;

  const BudgetStatistics({
    required this.totalBudget,
    required this.totalSpent,
    required this.remaining,
    required this.overallProgress,
    required this.activeBudgets,
    required this.completedBudgets,
    required this.exceededBudgets,
    required this.averageBudget,
    required this.averageSpending,
  });

  BudgetStatistics copyWith({
    double? totalBudget,
    double? totalSpent,
    double? remaining,
    double? overallProgress,
    int? activeBudgets,
    int? completedBudgets,
    int? exceededBudgets,
    double? averageBudget,
    double? averageSpending,
  }) {
    return BudgetStatistics(
      totalBudget: totalBudget ?? this.totalBudget,
      totalSpent: totalSpent ?? this.totalSpent,
      remaining: remaining ?? this.remaining,
      overallProgress: overallProgress ?? this.overallProgress,
      activeBudgets: activeBudgets ?? this.activeBudgets,
      completedBudgets: completedBudgets ?? this.completedBudgets,
      exceededBudgets: exceededBudgets ?? this.exceededBudgets,
      averageBudget: averageBudget ?? this.averageBudget,
      averageSpending: averageSpending ?? this.averageSpending,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetStatistics &&
        other.totalBudget == totalBudget &&
        other.totalSpent == totalSpent &&
        other.remaining == remaining &&
        other.overallProgress == overallProgress &&
        other.activeBudgets == activeBudgets &&
        other.completedBudgets == completedBudgets &&
        other.exceededBudgets == exceededBudgets &&
        other.averageBudget == averageBudget &&
        other.averageSpending == averageSpending;
  }

  @override
  int get hashCode => Object.hash(
        totalBudget,
        totalSpent,
        remaining,
        overallProgress,
        activeBudgets,
        completedBudgets,
        exceededBudgets,
        averageBudget,
        averageSpending,
      );
}
