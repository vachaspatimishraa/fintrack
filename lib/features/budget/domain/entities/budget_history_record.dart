class BudgetHistoryRecord {
  final String month;
  final int year;
  final double budgetAmount;
  final double spentAmount;
  final double remainingAmount;
  final double savings;
  final double utilizationPercentage;
  final String status; // Successful, Exceeded, etc.
  final DateTime createdAt;
  final DateTime updatedAt;

  const BudgetHistoryRecord({
    required this.month,
    required this.year,
    required this.budgetAmount,
    required this.spentAmount,
    required this.remainingAmount,
    required this.savings,
    required this.utilizationPercentage,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  BudgetHistoryRecord copyWith({
    String? month,
    int? year,
    double? budgetAmount,
    double? spentAmount,
    double? remainingAmount,
    double? savings,
    double? utilizationPercentage,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BudgetHistoryRecord(
      month: month ?? this.month,
      year: year ?? this.year,
      budgetAmount: budgetAmount ?? this.budgetAmount,
      spentAmount: spentAmount ?? this.spentAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      savings: savings ?? this.savings,
      utilizationPercentage: utilizationPercentage ?? this.utilizationPercentage,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetHistoryRecord &&
        other.month == month &&
        other.year == year &&
        other.budgetAmount == budgetAmount &&
        other.spentAmount == spentAmount &&
        other.remainingAmount == remainingAmount &&
        other.savings == savings &&
        other.utilizationPercentage == utilizationPercentage &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        month,
        year,
        budgetAmount,
        spentAmount,
        remainingAmount,
        savings,
        utilizationPercentage,
        status,
        createdAt,
        updatedAt,
      );
}
