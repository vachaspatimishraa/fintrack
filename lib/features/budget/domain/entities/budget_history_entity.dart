class BudgetHistoryEntity {
  final String uuid;
  final String budgetId;
  final String action;
  final String oldValue;
  final String newValue;
  final DateTime timestamp;
  final String deviceId;
  final String syncStatus;

  const BudgetHistoryEntity({
    required this.uuid,
    required this.budgetId,
    required this.action,
    required this.oldValue,
    required this.newValue,
    required this.timestamp,
    required this.deviceId,
    this.syncStatus = 'synced',
  });

  BudgetHistoryEntity copyWith({
    String? uuid,
    String? budgetId,
    String? action,
    String? oldValue,
    String? newValue,
    DateTime? timestamp,
    String? deviceId,
    String? syncStatus,
  }) {
    return BudgetHistoryEntity(
      uuid: uuid ?? this.uuid,
      budgetId: budgetId ?? this.budgetId,
      action: action ?? this.action,
      oldValue: oldValue ?? this.oldValue,
      newValue: newValue ?? this.newValue,
      timestamp: timestamp ?? this.timestamp,
      deviceId: deviceId ?? this.deviceId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BudgetHistoryEntity &&
        other.uuid == uuid &&
        other.budgetId == budgetId &&
        other.action == action &&
        other.oldValue == oldValue &&
        other.newValue == newValue &&
        other.timestamp == timestamp &&
        other.deviceId == deviceId &&
        other.syncStatus == syncStatus;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        budgetId,
        action,
        oldValue,
        newValue,
        timestamp,
        deviceId,
        syncStatus,
      );
}
