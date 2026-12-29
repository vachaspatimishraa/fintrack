import 'package:fintrack/core/utils/collection_equality.dart';

class GoalTemplateModel {
  final String uuid;
  final String title;
  final String category;
  final double? suggestedAmount;
  final String? description;
  final List<String> commonMilestones;

  const GoalTemplateModel({
    required this.uuid,
    required this.title,
    required this.category,
    this.suggestedAmount,
    this.description,
    this.commonMilestones = const [],
  });

  GoalTemplateModel copyWith({
    String? uuid,
    String? title,
    String? category,
    double? suggestedAmount,
    bool clearSuggestedAmount = false,
    String? description,
    bool clearDescription = false,
    List<String>? commonMilestones,
  }) {
    return GoalTemplateModel(
      uuid: uuid ?? this.uuid,
      title: title ?? this.title,
      category: category ?? this.category,
      suggestedAmount: clearSuggestedAmount ? null : (suggestedAmount ?? this.suggestedAmount),
      description: clearDescription ? null : (description ?? this.description),
      commonMilestones: commonMilestones ?? this.commonMilestones,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalTemplateModel &&
        other.uuid == uuid &&
        other.title == title &&
        other.category == category &&
        other.suggestedAmount == suggestedAmount &&
        other.description == description &&
        listEquals(other.commonMilestones, commonMilestones);
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        title,
        category,
        suggestedAmount,
        description,
        Object.hashAll(commonMilestones),
      );
}
