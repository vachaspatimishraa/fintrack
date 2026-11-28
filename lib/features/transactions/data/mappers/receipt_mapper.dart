import 'package:fintrack/core/database/isar/collections/receipt_model.dart';
import 'package:fintrack/features/transactions/domain/entities/receipt_entity.dart';

/// Maps between Isar [ReceiptModel] and domain [ReceiptEntity].
class ReceiptMapper {
  static ReceiptEntity toEntity(ReceiptModel model) {
    return ReceiptEntity(
      uuid: model.uuid,
      transactionId: model.transactionId,
      localPath: model.localPath,
      cloudUrl: model.cloudUrl,
      mimeType: model.mimeType,
      fileSize: model.fileSize,
      width: model.width,
      height: model.height,
      isUploaded: model.isUploaded,
      isDeleted: model.isDeleted,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
    );
  }

  static ReceiptModel toModel(ReceiptEntity entity) {
    return ReceiptModel()
      ..uuid = entity.uuid
      ..transactionId = entity.transactionId
      ..localPath = entity.localPath
      ..cloudUrl = entity.cloudUrl
      ..mimeType = entity.mimeType
      ..fileSize = entity.fileSize
      ..width = entity.width
      ..height = entity.height
      ..isUploaded = entity.isUploaded
      ..isDeleted = entity.isDeleted
      ..createdAt = entity.createdAt
      ..updatedAt = entity.updatedAt;
  }
}
