import 'dart:io';
import 'package:fintrack/features/transactions/domain/entities/receipt_entity.dart';

abstract class ReceiptRepository {
  Future<ReceiptEntity?> getReceiptByTransactionId(String transactionId);
  Future<void> saveReceipt(ReceiptEntity receipt);
  Future<void> deleteReceipt(String uuid);
  Future<ReceiptEntity> compressAndSaveReceiptLocally(String transactionId, File file);
  Future<void> uploadReceipt(String uuid);
}
