/// Pure domain entity representing a budget insight without Flutter UI dependencies.
class BudgetInsight {
  final String message;
  final String iconName;
  final int colorValue;
  final String type; // positive, negative, neutral

  const BudgetInsight({
    required this.message,
    required this.iconName,
    required this.colorValue,
    required this.type,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetInsight &&
        other.message == message &&
        other.iconName == iconName &&
        other.colorValue == colorValue &&
        other.type == type;
  }

  @override
  int get hashCode => Object.hash(message, iconName, colorValue, type);
}
