class ContributionEntity {
  final String uuid;
  final String goalId;
  final double amount;
  final String? note;
  final String? transactionId;
  final DateTime createdAt;

  const ContributionEntity({
    required this.uuid,
    required this.goalId,
    required this.amount,
    this.note,
    this.transactionId,
    required this.createdAt,
  });

  ContributionEntity copyWith({
    String? uuid,
    String? goalId,
    double? amount,
    String? note,
    String? transactionId,
    DateTime? createdAt,
  }) {
    return ContributionEntity(
      uuid: uuid ?? this.uuid,
      goalId: goalId ?? this.goalId,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      transactionId: transactionId ?? this.transactionId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ContributionEntity &&
        other.uuid == uuid &&
        other.goalId == goalId &&
        other.amount == amount &&
        other.note == note &&
        other.transactionId == transactionId &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode =>
      Object.hash(uuid, goalId, amount, note, transactionId, createdAt);
}
