import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/budget/domain/entities/budget_entity.dart';
import 'package:fintrack/features/budget/domain/repositories/budget_repository.dart';
import 'package:fintrack/features/home/presentation/widgets/app_navigation_drawer.dart';
import 'package:fintrack/features/reports/domain/entities/report_history_model.dart';
import 'package:fintrack/features/reports/providers/report_history_provider.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fintrack/shared/widgets/active_wallet_pill.dart';

class _FakeTxRepo implements TransactionRepository {
  final List<TransactionEntity> txs;
  _FakeTxRepo(this.txs);

  @override
  Future<List<TransactionEntity>> getTransactions() async => txs;

  @override
  Stream<List<TransactionEntity>> watchTransactions() => Stream.value(txs);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBudgetRepo implements BudgetRepository {
  final List<BudgetEntity> budgets;
  _FakeBudgetRepo(this.budgets);

  @override
  Future<List<BudgetEntity>> getActiveBudgets() async => budgets;

  @override
  Stream<List<BudgetEntity>> watchBudgets() => Stream.value(budgets);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  _FakeAuthNotifier() : super(const AuthState.guest());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Wallet-Scoped Analytics & Reports Isolation', () {
    test('AnalyticsRepositoryImpl strictly isolates metrics by selectedAccountId', () async {
      final now = DateTime(2026, 11, 27);
      final txs = [
        TransactionEntity(
          uuid: 'tx-nov-1',
          accountId: 'acc-nov',
          type: 'income',
          category: 'Salary',
          title: 'Nov Salary',
          amount: 5000,
          date: now,
        ),
        TransactionEntity(
          uuid: 'tx-nov-2',
          accountId: 'acc-nov',
          type: 'expense',
          category: 'Bills',
          title: 'Rent',
          amount: 1200,
          date: now,
        ),
        TransactionEntity(
          uuid: 'tx-food-1',
          accountId: 'acc-food',
          type: 'expense',
          category: 'Food',
          title: 'Biryani',
          amount: 350,
          date: now,
        ),
      ];

      final budgets = [
        BudgetEntity(
          uuid: 'b-nov',
          ownerId: '',
          title: 'Nov Budget',
          budgetType: 'overall',
          amount: 3000,
          accountId: 'acc-nov',
          spentAmount: 1200,
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 11, 30),
          createdAt: now,
          updatedAt: now,
        ),
        BudgetEntity(
          uuid: 'b-food',
          ownerId: '',
          title: 'Food Budget',
          budgetType: 'overall',
          amount: 1000,
          accountId: 'acc-food',
          spentAmount: 350,
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 11, 30),
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final novRepo = AnalyticsRepositoryImpl(
        _FakeTxRepo(txs),
        _FakeBudgetRepo(budgets),
        selectedAccountId: 'acc-nov',
      );
      final novState = await novRepo.getAnalyticsState();
      expect(novState.totalIncome, 5000);
      expect(novState.totalExpense, 1200);
      expect(novState.recentTransactions.map((t) => t.uuid), ['tx-nov-1', 'tx-nov-2']);

      final novMonthly = await novRepo.getMonthlyReport(now);
      expect(novMonthly.summary.income, 5000);
      expect(novMonthly.summary.expense, 1200);

      final foodRepo = AnalyticsRepositoryImpl(
        _FakeTxRepo(txs),
        _FakeBudgetRepo(budgets),
        selectedAccountId: 'acc-food',
      );
      final foodState = await foodRepo.getAnalyticsState();
      expect(foodState.totalIncome, 0);
      expect(foodState.totalExpense, 350);
      expect(foodState.recentTransactions.map((t) => t.uuid), ['tx-food-1']);
    });

    test('reportHistoryListProvider and storageUsageProvider filter strictly by active wallet',
        () async {
      SharedPreferences.setMockInitialValues({'current_account_uuid': 'acc-nov'});
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime(2026, 11, 27);

      final entries = [
        ReportHistoryEntry(
          id: 'r-nov',
          reportName: 'November Statement',
          reportType: 'Statement',
          exportFormat: 'PDF',
          filePath: '/tmp/nov.pdf',
          fileSize: 1024,
          pageCount: 1,
          createdAt: now,
          updatedAt: now,
          status: 'Available',
          template: 'Standard',
          filtersApplied: const {'accountId': 'acc-nov', 'accountName': 'November'},
          ownerId: 'local',
          syncStatus: 'local',
        ),
        ReportHistoryEntry(
          id: 'r-food',
          reportName: 'Food Statement',
          reportType: 'Statement',
          exportFormat: 'CSV',
          filePath: '/tmp/food.csv',
          fileSize: 512,
          pageCount: 1,
          createdAt: now,
          updatedAt: now,
          status: 'Available',
          template: 'Raw CSV',
          filtersApplied: const {'accountId': 'acc-food', 'accountName': 'Food'},
          ownerId: 'local',
          syncStatus: 'local',
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          reportHistoryStreamProvider.overrideWith((_) => Stream.value(entries)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(reportHistoryStreamProvider.future);
      expect(container.read(reportHistoryListProvider).map((e) => e.id), ['r-nov']);
      final novUsage = await container.read(storageUsageProvider.future);
      expect(novUsage['totalBytes'], 1024);
      expect(novUsage['fileCount'], 1);

      await container.read(currentAccountProvider.notifier).selectAccount('acc-food');
      expect(container.read(reportHistoryListProvider).map((e) => e.id), ['r-food']);
      final foodUsage = await container.read(storageUsageProvider.future);
      expect(foodUsage['totalBytes'], 512);
      expect(foodUsage['fileCount'], 1);
    });
  });

  group('Navigation & ActiveWalletPill', () {
    testWidgets('ActiveWalletPill shows selected wallet name and AppNavigationDrawer includes Goals',
        (tester) async {
      SharedPreferences.setMockInitialValues({'current_account_uuid': 'acc-nov'});
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime(2026, 11, 27);
      final accounts = [
        AccountEntity(
          uuid: 'acc-nov',
          name: 'November',
          balance: 3800,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            allAccountsStreamProvider.overrideWith((_) => Stream.value(accounts)),
            accountsStreamProvider.overrideWith((_) => Stream.value(accounts)),
          ],
          child: MaterialApp(
            home: Scaffold(
              appBar: AppBar(actions: const [ActiveWalletPill()]),
              drawer: const AppNavigationDrawer(),
              body: const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('November'), findsOneWidget);

      // Open hamburger drawer and confirm Goals is present
      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();
      expect(find.text('Goals'), findsOneWidget);
    });
  });
}
