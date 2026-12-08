class AuditLog {
  final String id;
  final String entityId;
  final String entityType;
  final String action;
  final String actorId;
  final DateTime timestamp;
  final String deviceId;
  final String appVersion;
  final String platform;
  final bool success;
  final String? failureCode;

  const AuditLog({
    required this.id,
    required this.entityId,
    required this.entityType,
    required this.action,
    required this.actorId,
    required this.timestamp,
    required this.deviceId,
    required this.appVersion,
    required this.platform,
    required this.success,
    this.failureCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'entityId': entityId,
      'entityType': entityType,
      'action': action,
      'actorId': actorId,
      'timestamp': timestamp.toIso8601String(),
      'deviceId': deviceId,
      'appVersion': appVersion,
      'platform': platform,
      'success': success,
      'failureCode': failureCode,
    };
  }

  AuditLog copyWith({
    String? id,
    String? entityId,
    String? entityType,
    String? action,
    String? actorId,
    DateTime? timestamp,
    String? deviceId,
    String? appVersion,
    String? platform,
    bool? success,
    String? failureCode,
  }) {
    return AuditLog(
      id: id ?? this.id,
      entityId: entityId ?? this.entityId,
      entityType: entityType ?? this.entityType,
      action: action ?? this.action,
      actorId: actorId ?? this.actorId,
      timestamp: timestamp ?? this.timestamp,
      deviceId: deviceId ?? this.deviceId,
      appVersion: appVersion ?? this.appVersion,
      platform: platform ?? this.platform,
      success: success ?? this.success,
      failureCode: failureCode ?? this.failureCode,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuditLog &&
        other.id == id &&
        other.entityId == entityId &&
        other.entityType == entityType &&
        other.action == action &&
        other.actorId == actorId &&
        other.timestamp == timestamp &&
        other.deviceId == deviceId &&
        other.appVersion == appVersion &&
        other.platform == platform &&
        other.success == success &&
        other.failureCode == failureCode;
  }

  @override
  int get hashCode => Object.hash(
        id,
        entityId,
        entityType,
        action,
        actorId,
        timestamp,
        deviceId,
        appVersion,
        platform,
        success,
        failureCode,
      );
}
