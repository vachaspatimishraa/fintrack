import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/utils/collection_equality.dart';
import 'package:fintrack/core/utils/date_range.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/home/domain/models/dashboard_model.dart';
import 'package:fintrack/features/home/domain/models/home_state.dart';
import 'package:fintrack/features/settings/domain/entities/app_information_entity.dart';
import 'package:fintrack/features/settings/domain/entities/backup_history_entity.dart';
import 'package:fintrack/features/settings/domain/entities/currency_entity.dart';
import 'package:fintrack/features/settings/domain/entities/language_entity.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/audit_log_model.dart';
import 'package:fintrack/features/transactions/domain/entities/failure_model.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_dto.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_event_bus.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_history_model.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_query_filter.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_state.dart';

void main() {
  final now = DateTime(2026, 11, 27, 14, 25);

  group('Pure collection equality helpers', () {
    test('listEquals and mapEquals handle equal and unequal values', () {
      expect(listEquals([1, 2], [1, 2]), isTrue);
      expect(listEquals([1, 2], [1, 3]), isFalse);
      expect(mapEquals({'a': true, 'b': false}, {'b': false, 'a': true}), isTrue);
      expect(mapEquals({'a': true}, {'a': false}), isFalse);
      expect(
        mapHashCode({'a': 1, 'b': 2}),
        equals(mapHashCode({'b': 2, 'a': 1})),
      );
    });
  });

  group('Home domain models value equality & copyWith', () {
    test('DashboardModel and HomeState implement equality and hashCode', () {
      final account = AccountEntity(uuid: 'a1', name: 'Cash', createdAt: now, updatedAt: now);
      final tx = TransactionEntity(
        uuid: 't1',
        accountId: 'a1',
        type: 'expense',
        category: 'Food',
        amount: 50,
        date: now,
      );
      final d1 = DashboardModel(currentAccount: account, income: 100, recentTransactions: [tx]);
      final d2 = d1.copyWith();
      expect(d1, equals(d2));
      expect(d1.hashCode, equals(d2.hashCode));
      expect(d1.copyWith(clearAccount: true) == d1, isFalse);

      final range = DateRange(start: now, end: now.add(const Duration(days: 1)));
      final h1 = HomeState(dashboard: d1, selectedDateRange: range);
      final h2 = h1.copyWith();
      expect(h1, equals(h2));
      expect(h1.hashCode, equals(h2.hashCode));
      expect(h1.copyWith(clearDateRange: true).selectedDateRange, isNull);
    });
  });

  group('Transaction domain models value equality & copyWith', () {
    test('TransactionState, TransactionFilters, TransactionQueryFilter, DTO, AuditLog, Failure, History', () {
      final f1 = TransactionFilters(query: 'food', dateRange: DateRange(start: now, end: now));
      expect(f1, equals(f1.copyWith()));
      expect(f1.hashCode, equals(f1.copyWith().hashCode));

      final s1 = TransactionState(
        transactions: [
          TransactionEntity(
            uuid: '1',
            type: 'expense',
            category: 'Food',
            amount: 25,
            date: now,
          ),
        ],
        filters: f1,
      );
      expect(s1, equals(s1.copyWith()));
      expect(s1.hashCode, equals(s1.copyWith().hashCode));

      const q1 = TransactionQueryFilter(categories: ['Food', 'Drink']);
      expect(q1, equals(q1.copyWith()));
      expect(q1.hashCode, equals(q1.copyWith().hashCode));

      final dto = TransactionDto(
        uuid: '1',
        accountId: 'a1',
        type: 'expense',
        categoryId: 'c1',
        category: 'Food',
        amount: 20,
        title: 'Lunch',
        currency: 'USD',
        paymentMethod: 'Cash',
        date: now,
      );
      expect(dto, equals(dto.copyWith()));
      expect(dto.hashCode, equals(dto.copyWith().hashCode));

      final log = AuditLog(
        id: '1',
        entityId: 'e1',
        entityType: 'tx',
        action: 'create',
        actorId: 'u1',
        timestamp: now,
        deviceId: 'd1',
        appVersion: '1.0.0',
        platform: 'android',
        success: true,
      );
      expect(log, equals(log.copyWith()));
      expect(log.hashCode, equals(log.copyWith().hashCode));

      const failure = Failure(code: 'E1', message: 'Oops', action: 'retry');
      expect(failure, equals(failure.copyWith()));
      expect(failure.hashCode, equals(failure.copyWith().hashCode));

      final hist = TransactionHistoryModel(
        uuid: 'h1',
        transactionUuid: 't1',
        action: 'edit',
        timestamp: now,
        details: 'updated amount',
      );
      expect(hist, equals(hist.copyWith()));
      expect(hist.copyWith(clearDetails: true).details, isNull);

      const ev = TransactionEvent(
        type: TransactionEventType.transactionCreated,
        transactionUuid: 't1',
        payload: {'k': 'v'},
      );
      expect(ev, equals(ev.copyWith()));
      expect(ev.hashCode, equals(ev.copyWith().hashCode));
    });
  });

  group('Settings domain entities value equality & copyWith', () {
    test('SettingsEntity, BackupHistoryEntity, CurrencyEntity, LanguageEntity, AppInformationEntity', () {
      const se1 = SettingsEntity(featureFlags: {'beta': true, 'charts': false});
      const se2 = SettingsEntity(featureFlags: {'charts': false, 'beta': true});
      expect(se1, equals(se2));
      expect(se1.hashCode, equals(se2.hashCode));
      expect(se1.copyWith(themeMode: 'dark') == se1, isFalse);

      final bh = BackupHistoryEntity(
        uuid: 'b1',
        backupName: 'full',
        backupType: 'manual',
        createdAt: now,
        fileSize: 1024,
        recordCount: 10,
        status: 'ok',
        checksum: 'abc',
        version: 1,
      );
      expect(bh, equals(bh.copyWith()));
      expect(bh.hashCode, equals(bh.copyWith().hashCode));

      const ce = CurrencyEntity(code: 'USD', name: 'US Dollar', symbol: r'$', locale: 'en_US');
      expect(ce, equals(ce.copyWith()));
      expect(ce.hashCode, equals(ce.copyWith().hashCode));

      const le = LanguageEntity(code: 'en', name: 'English', nativeName: 'English', locale: 'en_US');
      expect(le, equals(le.copyWith()));
      expect(le.hashCode, equals(le.copyWith().hashCode));

      final ai = AppInformationEntity(
        appName: 'FinTrack',
        packageName: 'com.fintrack.app',
        version: '1.0.0',
        buildNumber: '1',
        buildDate: now,
      );
      expect(ai, equals(ai.copyWith()));
      expect(ai.hashCode, equals(ai.copyWith().hashCode));
    });
  });
}
