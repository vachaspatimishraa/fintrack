/// Immutable domain entity representing a receipt attachment for a transaction.
class ReceiptEntity {
  final String uuid;
  final String transactionId;
  final String localPath;
  final String? cloudUrl;
  final String mimeType;
  final int fileSize;
  final int width;
  final int height;
  final bool isUploaded;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ReceiptEntity({
    required this.uuid,
    required this.transactionId,
    required this.localPath,
    this.cloudUrl,
    this.mimeType = 'image/jpeg',
    this.fileSize = 0,
    this.width = 0,
    this.height = 0,
    this.isUploaded = false,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  ReceiptEntity copyWith({
    String? uuid,
    String? transactionId,
    String? localPath,
    String? cloudUrl,
    bool clearCloudUrl = false,
    String? mimeType,
    int? fileSize,
    int? width,
    int? height,
    bool? isUploaded,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ReceiptEntity(
      uuid: uuid ?? this.uuid,
      transactionId: transactionId ?? this.transactionId,
      localPath: localPath ?? this.localPath,
      cloudUrl: clearCloudUrl ? null : (cloudUrl ?? this.cloudUrl),
      mimeType: mimeType ?? this.mimeType,
      fileSize: fileSize ?? this.fileSize,
      width: width ?? this.width,
      height: height ?? this.height,
      isUploaded: isUploaded ?? this.isUploaded,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReceiptEntity &&
        other.uuid == uuid &&
        other.transactionId == transactionId &&
        other.localPath == localPath &&
        other.cloudUrl == cloudUrl &&
        other.mimeType == mimeType &&
        other.fileSize == fileSize &&
        other.width == width &&
        other.height == height &&
        other.isUploaded == isUploaded &&
        other.isDeleted == isDeleted &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        uuid,
        transactionId,
        localPath,
        cloudUrl,
        mimeType,
        fileSize,
        width,
        height,
        isUploaded,
        isDeleted,
        createdAt,
        updatedAt,
      );
}
