class BackupHistoryEntity {
  final String uuid;
  final String backupName;
  final String backupType;
  final DateTime createdAt;
  final int fileSize;
  final int recordCount;
  final String status;
  final String checksum;
  final int version;

  const BackupHistoryEntity({
    required this.uuid,
    required this.backupName,
    required this.backupType,
    required this.createdAt,
    required this.fileSize,
    required this.recordCount,
    required this.status,
    required this.checksum,
    required this.version,
  });

  BackupHistoryEntity copyWith({
    String? uuid,
    String? backupName,
    String? backupType,
    DateTime? createdAt,
    int? fileSize,
    int? recordCount,
    String? status,
    String? checksum,
    int? version,
  }) {
    return BackupHistoryEntity(
      uuid: uuid ?? this.uuid,
      backupName: backupName ?? this.backupName,
      backupType: backupType ?? this.backupType,
      createdAt: createdAt ?? this.createdAt,
      fileSize: fileSize ?? this.fileSize,
      recordCount: recordCount ?? this.recordCount,
      status: status ?? this.status,
      checksum: checksum ?? this.checksum,
      version: version ?? this.version,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BackupHistoryEntity &&
        other.uuid == uuid &&
        other.backupName == backupName &&
        other.backupType == backupType &&
        other.createdAt == createdAt &&
        other.fileSize == fileSize &&
        other.recordCount == recordCount &&
        other.status == status &&
        other.checksum == checksum &&
        other.version == version;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        backupName,
        backupType,
        createdAt,
        fileSize,
        recordCount,
        status,
        checksum,
        version,
      );
}
