import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/features/accounts/data/mappers/account_mapper.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';

void main() {
  group('AccountEntity & AccountMapper', () {
    final now = DateTime(2026, 11, 27, 14, 20);

    test('supports value equality and copyWith including clear flags', () {
      final a = AccountEntity(
        uuid: 'acc-1',
        name: 'Primary Bank',
        type: 'Bank',
        balance: 2500.5,
        icon: 'bank',
        colorValue: 0xFF009688,
        createdAt: now,
        updatedAt: now,
        userId: 'user-1',
        isSynced: true,
        isArchived: false,
        isDeleted: false,
        notes: 'Salary',
      );
      final b = a.copyWith();
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));

      final cleared = a.copyWith(clearNotes: true, clearUserId: true, name: 'Updated');
      expect(cleared.notes, isNull);
      expect(cleared.userId, isNull);
      expect(cleared.name, 'Updated');
      expect(cleared == a, isFalse);
    });

    test('AccountMapper round-trips between AccountModel and AccountEntity', () {
      final model = AccountModel()
        ..uuid = 'acc-2'
        ..name = 'Cash'
        ..type = 'Cash'
        ..balance = 300.0
        ..icon = 'wallet'
        ..colorValue = 0xFF3F51B5
        ..createdAt = now
        ..updatedAt = now
        ..userId = 'user-2'
        ..isSynced = false
        ..isArchived = true
        ..isDeleted = false
        ..notes = 'Emergency';

      final entity = AccountMapper.toEntity(model);
      expect(entity.uuid, 'acc-2');
      expect(entity.isArchived, isTrue);
      expect(entity.notes, 'Emergency');

      final roundTrip = AccountMapper.toModel(entity, existingId: 42);
      expect(roundTrip.id, 42);
      expect(AccountMapper.toEntity(roundTrip), equals(entity));
    });
  });
}
