class TransactionHistoryModel {
  final String uuid;
  final String transactionUuid;
  final String action; // create, edit, delete, restore, duplicate
  final DateTime timestamp;
  final String? details;

  const TransactionHistoryModel({
    required this.uuid,
    required this.transactionUuid,
    required this.action,
    required this.timestamp,
    this.details,
  });

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'transaction_uuid': transactionUuid,
      'action': action,
      'timestamp': timestamp.toIso8601String(),
      'details': details,
    };
  }

  factory TransactionHistoryModel.fromJson(Map<String, dynamic> json) {
    return TransactionHistoryModel(
      uuid: json['uuid'] as String,
      transactionUuid: json['transaction_uuid'] as String,
      action: json['action'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      details: json['details'] as String?,
    );
  }

  TransactionHistoryModel copyWith({
    String? uuid,
    String? transactionUuid,
    String? action,
    DateTime? timestamp,
    String? details,
    bool clearDetails = false,
  }) {
    return TransactionHistoryModel(
      uuid: uuid ?? this.uuid,
      transactionUuid: transactionUuid ?? this.transactionUuid,
      action: action ?? this.action,
      timestamp: timestamp ?? this.timestamp,
      details: clearDetails ? null : (details ?? this.details),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionHistoryModel &&
        other.uuid == uuid &&
        other.transactionUuid == transactionUuid &&
        other.action == action &&
        other.timestamp == timestamp &&
        other.details == details;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        transactionUuid,
        action,
        timestamp,
        details,
      );
}
