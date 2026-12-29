class GoalSyncStatus {
  final bool isSyncing;
  final DateTime? lastSyncAt;
  final int pendingItems;
  final String? error;

  const GoalSyncStatus({
    required this.isSyncing,
    this.lastSyncAt,
    required this.pendingItems,
    this.error,
  });

  GoalSyncStatus copyWith({
    bool? isSyncing,
    DateTime? lastSyncAt,
    bool clearLastSyncAt = false,
    int? pendingItems,
    String? error,
    bool clearError = false,
  }) {
    return GoalSyncStatus(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: clearLastSyncAt ? null : (lastSyncAt ?? this.lastSyncAt),
      pendingItems: pendingItems ?? this.pendingItems,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalSyncStatus &&
        other.isSyncing == isSyncing &&
        other.lastSyncAt == lastSyncAt &&
        other.pendingItems == pendingItems &&
        other.error == error;
  }

  @override
  int get hashCode => Object.hash(isSyncing, lastSyncAt, pendingItems, error);
}
