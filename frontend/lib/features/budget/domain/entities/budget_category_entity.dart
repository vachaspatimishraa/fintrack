class BudgetCategoryEntity {
  final String uuid;
  final String budgetId;
  final String categoryId;
  final double allocatedAmount;
  final double spentAmount;
  final double remainingAmount;
  final double progress;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BudgetCategoryEntity({
    required this.uuid,
    required this.budgetId,
    required this.categoryId,
    required this.allocatedAmount,
    this.spentAmount = 0.0,
    this.remainingAmount = 0.0,
    this.progress = 0.0,
    required this.createdAt,
    required this.updatedAt,
  });

  BudgetCategoryEntity copyWith({
    String? uuid,
    String? budgetId,
    String? categoryId,
    double? allocatedAmount,
    double? spentAmount,
    double? remainingAmount,
    double? progress,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BudgetCategoryEntity(
      uuid: uuid ?? this.uuid,
      budgetId: budgetId ?? this.budgetId,
      categoryId: categoryId ?? this.categoryId,
      allocatedAmount: allocatedAmount ?? this.allocatedAmount,
      spentAmount: spentAmount ?? this.spentAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      progress: progress ?? this.progress,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetCategoryEntity &&
        other.uuid == uuid &&
        other.budgetId == budgetId &&
        other.categoryId == categoryId &&
        other.allocatedAmount == allocatedAmount &&
        other.spentAmount == spentAmount &&
        other.remainingAmount == remainingAmount &&
        other.progress == progress &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        budgetId,
        categoryId,
        allocatedAmount,
        spentAmount,
        remainingAmount,
        progress,
        createdAt,
        updatedAt,
      );
}
