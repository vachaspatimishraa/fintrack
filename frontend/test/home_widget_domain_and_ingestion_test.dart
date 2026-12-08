import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/accounts/domain/repositories/account_repository.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_snapshot_service.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_transaction_ingestor.dart';
import 'package:fintrack/features/home_widgets/domain/entities/pending_widget_transaction.dart';
import 'package:fintrack/features/home_widgets/domain/entities/wallet_widget_config.dart';
import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/domain/repositories/transaction_repository.dart';

class _FakeTxRepo implements TransactionRepository {
  final Map<String, TransactionEntity> store = {};

  @override
  Future<TransactionEntity?> getTransactionByUuid(String uuid) async => store[uuid];

  @override
  Future<void> saveTransaction(TransactionEntity transaction) async {
    store[transaction.uuid] = transaction;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccountRepo implements AccountRepository {
  final List<AccountEntity> accounts;
  _FakeAccountRepo(this.accounts);

  @override
  Future<List<AccountEntity>> getAccounts() async => accounts;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Home Widget Domain Entities & Smart Input Parser', () {
    test('WalletWidgetConfig preserves value equality, copyWith, and JSON round-trip', () {
      final now = DateTime(2026, 11, 27, 10, 30);
      final cfg = WalletWidgetConfig(
        widgetId: '42',
        widgetName: 'Food',
        accountId: 'acc-food',
        accountName: 'Food',
        accountBalance: 2450.5,
        currencySymbol: '₹',
        selectedType: 'expense',
        lastIncomeCategory: 'Salary',
        lastExpenseCategory: 'Food',
        updatedAt: now,
      );

      final roundTrip = WalletWidgetConfig.fromJson(cfg.toJson());
      expect(roundTrip, cfg);
      expect(roundTrip.hashCode, cfg.hashCode);
      expect(cfg.lastSelectedCategoryForActiveType, 'Food');

      final asIncome = cfg.copyWith(selectedType: 'income');
      expect(asIncome.lastSelectedCategoryForActiveType, 'Salary');
      expect(asIncome == cfg, isFalse);
    });

    test('QuickTransactionInputParser handles optional title + amount and trailing smart parsing', () {
      // Explicit amount with optional empty title
      final amountOnly = QuickTransactionInputParser.parse(
        rawTitle: '',
        rawAmount: '150',
      );
      expect(amountOnly, const ParsedQuickTransactionInput(title: '', amount: 150.0));

      final explicit = QuickTransactionInputParser.parse(
        rawTitle: 'Lunch',
        rawAmount: '150.50',
      );
      expect(explicit, const ParsedQuickTransactionInput(title: 'Lunch', amount: 150.5));

      final smartInt = QuickTransactionInputParser.parse(
        rawTitle: 'Biryani 220',
        rawAmount: '',
      );
      expect(smartInt, const ParsedQuickTransactionInput(title: 'Biryani', amount: 220.0));

      expect(QuickTransactionInputParser.parse(rawTitle: '', rawAmount: ''), isNull);
      expect(QuickTransactionInputParser.parse(rawTitle: 'Coffee', rawAmount: ''), isNull);
      expect(QuickTransactionInputParser.parse(rawTitle: 'Coffee', rawAmount: '-20'), isNull);
    });

    test('PendingWidgetTransaction allows optional title while enforcing mandatory category', () {
      const noTitle = PendingWidgetTransaction(
        pendingId: 'p-1',
        widgetId: '10',
        accountId: 'acc-1',
        type: 'expense',
        title: '',
        amount: 310,
        category: 'Food',
        createdAtMillis: 1700000000000,
      );
      expect(noTitle.isValid, isTrue);
      expect(PendingWidgetTransaction.fromJson(noTitle.toJson()), noTitle);

      // Missing category is invalid
      expect(noTitle.copyWith(category: '').isValid, isFalse);
      expect(noTitle.copyWith(amount: 0).isValid, isFalse);
      expect(noTitle.copyWith(type: 'transfer').isValid, isFalse);
      expect(noTitle.copyWith(accountId: '').isValid, isFalse);
    });
  });

  group('WidgetSnapshotService & WidgetTransactionIngestor', () {
    test('preserves exact app category order and flushes optional-title transactions idempotently',
        () async {
      final now = DateTime(2026, 11, 27);
      final accounts = [
        AccountEntity(
          uuid: 'acc-nov',
          name: 'November',
          balance: 10000,
          createdAt: now,
          updatedAt: now,
        ),
        AccountEntity(
          uuid: 'acc-food',
          name: 'Food',
          balance: 2000,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final appCategories = [
        CategoryEntity(
          uuid: 'c2',
          name: 'Food',
          type: 'expense',
          icon: '🌯',
          order: 4,
          createdAt: now,
          updatedAt: now,
        ),
        CategoryEntity(
          uuid: 'c2-dup',
          name: 'Food',
          type: 'expense',
          icon: '🌯',
          order: 5,
          createdAt: now,
          updatedAt: now,
        ),
        CategoryEntity(
          uuid: 'c1',
          name: 'Transport',
          type: 'expense',
          icon: '🚕',
          order: 0,
          createdAt: now,
          updatedAt: now,
        ),
        CategoryEntity(
          uuid: 'c3',
          name: 'Salary',
          type: 'income',
          icon: '💰',
          order: 0,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final pendingPayload = [
        const PendingWidgetTransaction(
          pendingId: 'tx-widget-1',
          widgetId: '7',
          accountId: 'acc-food',
          type: 'expense',
          title: '',
          amount: 120,
          category: 'Food',
          createdAtMillis: 1732700000000,
        ).toJson(),
        // Missing category should be skipped
        const PendingWidgetTransaction(
          pendingId: 'tx-widget-bad',
          widgetId: '8',
          accountId: 'acc-nov',
          type: 'income',
          title: 'Bonus',
          amount: 250,
          category: '',
          createdAtMillis: 1732700100000,
        ).toJson(),
      ];

      SharedPreferences.setMockInitialValues({
        WidgetTransactionIngestor.pendingQueueKey: jsonEncode(pendingPayload),
      });
      final prefs = await SharedPreferences.getInstance();

      var refreshCount = 0;
      final snapshotService = WidgetSnapshotService(
        prefs,
        onRefreshWidgets: () async => refreshCount++,
      );
      await snapshotService.writeCategoriesSnapshot(appCategories);

      final catSnapshot = jsonDecode(
        prefs.getString(WidgetSnapshotService.categoriesSnapshotKey)!,
      ) as Map<String, dynamic>;
      final expenseCats = catSnapshot['expense'] as List;
      expect(expenseCats.map((e) => e['name']).toList(), ['Transport', 'Food']);
      expect(expenseCats.map((e) => e['icon']).toList(), ['🚕', '🌯']);

      await snapshotService.writeThemeSnapshot(themeMode: 'dark', amoledMode: true);
      final themeSnapshot = jsonDecode(
        prefs.getString(WidgetSnapshotService.themeSnapshotKey)!,
      ) as Map<String, dynamic>;
      expect(themeSnapshot['themeMode'], 'dark');
      expect(themeSnapshot['amoledMode'], isTrue);

      final txRepo = _FakeTxRepo();
      final accountRepo = _FakeAccountRepo(accounts);
      final ingestor = WidgetTransactionIngestor(
        prefs: prefs,
        transactionRepository: txRepo,
        accountRepository: accountRepo,
        snapshotService: snapshotService,
      );

      final count = await ingestor.flushPending(reloadPrefs: false);
      expect(count, 1);
      expect(txRepo.store['tx-widget-1']?.title, '');
      expect(txRepo.store['tx-widget-1']?.description, '');
      expect(txRepo.store['tx-widget-1']?.category, 'Food');
      expect(refreshCount, 2);
      expect(await ingestor.flushPending(reloadPrefs: false), 0);
    });
  });
}
