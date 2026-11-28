import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/analytics/domain/entities/analytics_state.dart';
import 'package:fintrack/features/analytics/providers/analytics_provider.dart';
import 'package:fintrack/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:fintrack/features/analytics/presentation/widgets/skeleton_loaders.dart';
import 'package:fintrack/features/budget/domain/entities/budget_analytics.dart';
import 'package:fintrack/features/budget/domain/entities/budget_dashboard_data.dart';
import 'package:fintrack/features/budget/domain/entities/budget_statistics.dart';
import 'package:fintrack/features/budget/presentation/screens/budget_dashboard_screen.dart';
import 'package:fintrack/features/budget/presentation/widgets/overall_budget_card.dart';
import 'package:fintrack/features/budget/providers/budget_analytics_provider.dart';
import 'package:fintrack/features/budget/providers/budget_provider.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/providers/transaction_provider.dart';
import 'package:fintrack/features/home/domain/models/dashboard_model.dart';
import 'package:fintrack/features/home/domain/models/home_state.dart';
import 'package:fintrack/features/home/presentation/screens/home_screen.dart';
import 'package:fintrack/features/home/providers/home_provider.dart';
import 'package:fintrack/shared/widgets/adaptive_layout.dart';

void main() {
  group('AdaptiveLayout & AdaptiveDualPane', () {
    test('classifies phone, foldable/medium, and tablet widths accurately', () {
      expect(AdaptiveLayout.classifyWidth(390), AdaptiveScreenClass.compact);
      expect(AdaptiveLayout.classifyWidth(700), AdaptiveScreenClass.medium);
      expect(AdaptiveLayout.classifyWidth(1340), AdaptiveScreenClass.expanded);
    });

    testWidgets('renders side-by-side panes on 1340dp tablet and stacked view on 390dp phone',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1340, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: AdaptiveDualPane(
            primary: const Text('Left Pane'),
            secondary: const Text('Right Pane'),
            compactBuilder: (_) => const Text('Compact Column'),
          ),
        ),
      );
      expect(find.text('Left Pane'), findsOneWidget);
      expect(find.text('Right Pane'), findsOneWidget);
      expect(find.text('Compact Column'), findsNothing);
      final leftOffset = tester.getTopLeft(find.text('Left Pane'));
      final rightOffset = tester.getTopLeft(find.text('Right Pane'));
      expect(rightOffset.dx, greaterThan(leftOffset.dx));

      // Phone width collapses to compact builder
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpAndSettle();
      expect(find.text('Compact Column'), findsOneWidget);
      expect(find.text('Left Pane'), findsNothing);
    });

    testWidgets('respects vertical foldable hinge DisplayFeature for dual-pane mode',
        (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(720, 700),
            displayFeatures: [
              ui.DisplayFeature(
                bounds: Rect.fromLTWH(350, 0, 24, 700),
                type: ui.DisplayFeatureType.hinge,
                state: ui.DisplayFeatureState.postureHalfOpened,
              ),
            ],
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AdaptiveDualPane(
              primary: const Text('Hinge Left'),
              secondary: const Text('Hinge Right'),
              compactBuilder: (_) => const Text('Phone'),
            ),
          ),
        ),
      );

      expect(find.text('Hinge Left'), findsOneWidget);
      expect(find.text('Hinge Right'), findsOneWidget);
      expect(find.text('Phone'), findsNothing);
    });

    testWidgets('AdaptiveCenteredBody caps content width on tablet and expands on phone',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1340, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdaptiveCenteredBody(
              maxWidth: 760,
              child: Card(child: Text('Centered Form')),
            ),
          ),
        ),
      );

      final tabletCardSize = tester.getSize(find.byType(Card));
      expect(tabletCardSize.width, 760);

      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdaptiveCenteredBody(
              maxWidth: 760,
              child: Card(child: Text('Centered Form')),
            ),
          ),
        ),
      );

      final phoneCardSize = tester.getSize(find.byType(Card));
      expect(phoneCardSize.width, 390);
    });

    testWidgets('SkeletonChart wraps CustomPaint in Semantics for screen readers', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SkeletonChart()),
        ),
      );

      expect(find.bySemanticsLabel('Loading chart data'), findsOneWidget);
    });
  });

  group('Tablet dual-pane & a11y compliance on core screens', () {
    testWidgets('AnalyticsScreen lays out KPI summary and destinations side-by-side on 1340x800',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1340, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final sampleTx = TransactionEntity(
        uuid: 'tx-1',
        type: 'expense',
        category: 'Food',
        amount: 42.0,
        date: DateTime(2026, 11, 27),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAccountModelProvider.overrideWithValue(null),
            analyticsStreamProvider.overrideWith(
              (_) => Stream.value(
                AnalyticsState(
                  totalBalance: 1500,
                  totalIncome: 2000,
                  totalExpense: 500,
                  savings: 1500,
                  recentTransactions: [sampleTx],
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: AnalyticsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final kpiX = tester.getTopLeft(find.text('Net Worth / Balance')).dx;
      final healthX = tester.getTopLeft(find.text('Financial Health Score')).dx;
      expect(healthX, greaterThan(kpiX));

      final healthTileSize = tester.getSize(find.widgetWithText(ListTile, 'Financial Health Score'));
      expect(healthTileSize.height, greaterThanOrEqualTo(48));
    });

    testWidgets('BudgetDashboardScreen lays out dual panes on 1340x800', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1340, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const data = BudgetDashboardData(
        overallBudget: null,
        categoryBudgets: [],
        statistics: BudgetStatistics(
          totalBudget: 1000,
          totalSpent: 250,
          remaining: 750,
          overallProgress: 25,
          activeBudgets: 1,
          completedBudgets: 0,
          exceededBudgets: 0,
          averageBudget: 1000,
          averageSpending: 250,
        ),
        alerts: [],
        recommendations: [],
        recentActivity: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAccountModelProvider.overrideWithValue(null),
            budgetDashboardProvider.overrideWith((_) async => data),
            budgetAnalyticsProvider.overrideWith(
              (_) async => const BudgetAnalytics(
                currentMonthBudget: 1000,
                currentMonthSpent: 250,
                remainingBudget: 750,
                utilizationPercentage: 25,
                averageDailySpending: 10,
                remainingDailyLimit: 35,
                monthlySavings: 750,
                overspentAmount: 0,
                forecastedSpending: 300,
                budgetEfficiencyScore: 90,
                healthStatus: 'Excellent',
                successRate: 100,
              ),
            ),
          ],
          child: const MaterialApp(home: BudgetDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AdaptiveDualPane), findsOneWidget);
      final leftPaneX = tester.getTopLeft(find.byType(OverallBudgetCard)).dx;
      final rightPaneX = tester.getTopLeft(find.text('Quick Actions')).dx;
      expect(rightPaneX, greaterThan(leftPaneX));
    });

    testWidgets('DashboardTab uses dual pane and >=48dp touch targets on 1340x800', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1340, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({
        'current_account_uuid': 'acc-1',
        'initial_permissions_prompted': true,
      });
      final prefs = await SharedPreferences.getInstance();

      final now = DateTime(2026, 11, 27);
      final account = AccountEntity(
        uuid: 'acc-1',
        name: 'Primary Wallet',
        balance: 5000,
        createdAt: now,
        updatedAt: now,
      );
      final dashboard = DashboardModel(
        currentAccount: account,
        income: 1200,
        expense: 400,
        balance: 5000,
        transactionCount: 1,
        recentTransactions: [
          TransactionEntity(
            uuid: 'tx-1',
            accountId: 'acc-1',
            type: 'expense',
            category: 'Food',
            title: 'Lunch',
            amount: 400,
            date: now,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authProvider.overrideWith((_) => _StaticAuthNotifier()),
            accountsStreamProvider.overrideWith((_) => Stream.value([account])),
            homeStateProvider.overrideWith(
              (_) => _StaticHomeNotifier(HomeState(isLoading: false, dashboard: dashboard)),
            ),
            transactionsStreamProvider.overrideWith((_) => Stream.value(dashboard.recentTransactions)),
          ],
          child: const MaterialApp(home: DashboardTab()),
        ),
      );
      await tester.pumpAndSettle();

      final overviewX = tester.getTopLeft(find.text('Primary Wallet')).dx;
      final listX = tester.getTopLeft(find.text('Lunch')).dx;
      expect(listX, greaterThan(overviewX));

      final buttons = tester.widgetList<ElevatedButton>(find.byType(ElevatedButton)).toList();
      expect(find.text('Cash In'), findsNothing);
      expect(find.text('Cash Out'), findsNothing);
      expect(find.text('Income'), findsWidgets);
      expect(find.text('Expense'), findsWidgets);
      for (final btn in buttons) {
        final renderSize = tester.getSize(find.byWidget(btn));
        expect(renderSize.height, greaterThanOrEqualTo(48));
      }
    });
  });
}

class _StaticAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  _StaticAuthNotifier() : super(const AuthState.guest());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StaticHomeNotifier extends StateNotifier<HomeState> implements HomeStateNotifier {
  _StaticHomeNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
