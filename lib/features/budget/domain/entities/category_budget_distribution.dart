class CategoryBudgetDistribution {
  final String categoryId;
  final String categoryName;
  final double allocatedAmount;
  final double spentAmount;
  final double percentageOfTotalBudget;
  final double progress;

  const CategoryBudgetDistribution({
    required this.categoryId,
    required this.categoryName,
    required this.allocatedAmount,
    required this.spentAmount,
    required this.percentageOfTotalBudget,
    required this.progress,
  });

  CategoryBudgetDistribution copyWith({
    String? categoryId,
    String? categoryName,
    double? allocatedAmount,
    double? spentAmount,
    double? percentageOfTotalBudget,
    double? progress,
  }) {
    return CategoryBudgetDistribution(
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      allocatedAmount: allocatedAmount ?? this.allocatedAmount,
      spentAmount: spentAmount ?? this.spentAmount,
      percentageOfTotalBudget: percentageOfTotalBudget ?? this.percentageOfTotalBudget,
      progress: progress ?? this.progress,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryBudgetDistribution &&
        other.categoryId == categoryId &&
        other.categoryName == categoryName &&
        other.allocatedAmount == allocatedAmount &&
        other.spentAmount == spentAmount &&
        other.percentageOfTotalBudget == percentageOfTotalBudget &&
        other.progress == progress;
  }

  @override
  int get hashCode => Object.hash(
        categoryId,
        categoryName,
        allocatedAmount,
        spentAmount,
        percentageOfTotalBudget,
        progress,
      );
}
