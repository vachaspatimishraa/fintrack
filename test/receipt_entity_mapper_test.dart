import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/database/isar/collections/receipt_model.dart';
import 'package:fintrack/features/transactions/data/mappers/receipt_mapper.dart';
import 'package:fintrack/features/transactions/domain/entities/receipt_entity.dart';

void main() {
  group('ReceiptEntity & ReceiptMapper', () {
    final now = DateTime(2026, 11, 27, 13, 55);

    test('supports value equality and copyWith including clearCloudUrl', () {
      final a = ReceiptEntity(
        uuid: 'r-1',
        transactionId: 'tx-1',
        localPath: '/tmp/receipt.jpg',
        cloudUrl: 'https://example.com/r-1.jpg',
        mimeType: 'image/jpeg',
        fileSize: 2048,
        width: 800,
        height: 600,
        isUploaded: true,
        isDeleted: false,
        createdAt: now,
        updatedAt: now,
      );

      final b = ReceiptEntity(
        uuid: 'r-1',
        transactionId: 'tx-1',
        localPath: '/tmp/receipt.jpg',
        cloudUrl: 'https://example.com/r-1.jpg',
        mimeType: 'image/jpeg',
        fileSize: 2048,
        width: 800,
        height: 600,
        isUploaded: true,
        isDeleted: false,
        createdAt: now,
        updatedAt: now,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));

      final cleared = a.copyWith(clearCloudUrl: true, isUploaded: false);
      expect(cleared.cloudUrl, isNull);
      expect(cleared.isUploaded, isFalse);
      expect(cleared == a, isFalse);
    });

    test('ReceiptMapper round-trips between ReceiptModel and ReceiptEntity', () {
      final model = ReceiptModel()
        ..uuid = 'r-2'
        ..transactionId = 'tx-2'
        ..localPath = '/tmp/receipt.png'
        ..cloudUrl = null
        ..mimeType = 'image/png'
        ..fileSize = 4096
        ..width = 1024
        ..height = 1024
        ..isUploaded = false
        ..isDeleted = false
        ..createdAt = now
        ..updatedAt = now;

      final entity = ReceiptMapper.toEntity(model);
      expect(entity.uuid, 'r-2');
      expect(entity.transactionId, 'tx-2');
      expect(entity.localPath, '/tmp/receipt.png');
      expect(entity.mimeType, 'image/png');
      expect(entity.fileSize, 4096);

      final roundTrip = ReceiptMapper.toModel(entity);
      expect(ReceiptMapper.toEntity(roundTrip), equals(entity));
    });
  });
}
