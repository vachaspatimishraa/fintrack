import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/transactions/domain/entities/receipt_entity.dart';
import 'package:fintrack/features/transactions/providers/transaction_provider.dart';

class ReceiptController {
  final Ref _ref;

  ReceiptController(this._ref);

  Future<ReceiptEntity?> getReceiptByTransactionId(String transactionId) {
    return _ref.read(receiptRepositoryProvider).getReceiptByTransactionId(transactionId);
  }

  Future<ReceiptEntity> attachReceipt(String transactionId, File file) {
    return _ref.read(receiptRepositoryProvider).compressAndSaveReceiptLocally(transactionId, file);
  }

  Future<void> deleteReceipt(String uuid) {
    return _ref.read(receiptRepositoryProvider).deleteReceipt(uuid);
  }
}

final receiptControllerProvider = Provider<ReceiptController>((ref) {
  return ReceiptController(ref);
});
