import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/features/transactions/data/mappers/transaction_mapper.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  group('Past Transaction Edit Date Preservation Tests', () {
    test('Editing a Nov 26 cash-in transaction on Dec 29 preserves Nov 26 date', () {
      final originalDate = DateTime(2026, 11, 26, 14, 35, 20);
      final original = TransactionEntity(
        uuid: 'tx-nov-26',
        accountId: 'acc-1',
        type: 'income',
        categoryId: 'Salary',
        category: 'Salary',
        amount: 5000,
        title: 'Cash In',
        description: 'Client payment',
        date: originalDate,
        createdAt: originalDate,
        updatedAt: originalDate,
      );

      final edited = original.copyWith(
        amount: 5500,
        title: 'Updated Cash In',
        date: original.date,
        updatedAt: DateTime(2026, 12, 29, 17, 5),
      );

      expect(edited.date.year, 2026);
      expect(edited.date.month, 11);
      expect(edited.date.day, 26);
      expect(edited.date.hour, 14);
      expect(edited.date.minute, 35);
      expect(edited.createdAt, originalDate);
      expect(edited.amount, 5500);
    });

    test('TransactionModel.fromJson preserves Nov 26 even when transaction_date is ISO timestamp', () {
      final payload = {
        'id': 'tx-iso-date',
        'account_id': 'acc-1',
        'type': 'income',
        'category': 'Cash In',
        'amount': 2500,
        'title': 'Past Deposit',
        'transaction_date': '2026-11-26T00:00:00.000Z',
        'transaction_time': '09:45:10.123',
        'created_at': '2026-11-26T04:15:10.000Z',
        'updated_at': '2026-12-29T11:30:00.000Z',
      };

      final model = TransactionModel.fromJson(payload);
      expect(model.date.year, 2026);
      expect(model.date.month, 11);
      expect(model.date.day, 26);
      expect(model.date.hour, 9);
      expect(model.date.minute, 45);
      expect(model.date.second, 10);

      final entity = TransactionMapper.fromJson(payload);
      expect(entity.date.year, 2026);
      expect(entity.date.month, 11);
      expect(entity.date.day, 26);
    });

    test('TransactionModel.fromJson handles plain YYYY-MM-DD and falls back cleanly', () {
      final plainPayload = {
        'id': 'tx-plain-date',
        'account_id': 'acc-1',
        'type': 'expense',
        'amount': 400,
        'transaction_date': '2026-11-26',
        'transaction_time': '18:20:00',
      };
      final plain = TransactionModel.fromJson(plainPayload);
      expect(plain.date, DateTime(2026, 11, 26, 18, 20, 0));
    });
  });
}
