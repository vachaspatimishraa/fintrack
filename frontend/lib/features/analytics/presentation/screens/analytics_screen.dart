import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/utils/formatter.dart';
import 'package:fintrack/features/analytics/domain/entities/analytics_state.dart';
import 'package:fintrack/features/analytics/providers/analytics_provider.dart';
import 'package:fintrack/features/analytics/presentation/widgets/dashboard_widgets.dart';
import 'package:fintrack/features/analytics/presentation/screens/calendar_analytics_screen.dart';
import 'package:fintrack/features/analytics/presentation/screens/spending_trend_screen.dart';
import 'package:fintrack/features/analytics/presentation/screens/monthly_report_screen.dart';
import 'package:fintrack/features/analytics/presentation/screens/yearly_report_screen.dart';
import 'package:fintrack/features/analytics/presentation/screens/custom_report_screen.dart';
import 'package:fintrack/features/analytics/presentation/screens/financial_health_screen.dart';
import 'package:fintrack/features/analytics/presentation/screens/ai_insights_screen.dart';
import 'package:fintrack/features/transactions/presentation/screens/add_edit_transaction_screen.dart';
import 'package:fintrack/shared/widgets/active_wallet_pill.dart';
import 'package:fintrack/shared/widgets/adaptive_layout.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(analyticsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        actions: const [ActiveWalletPill()],
      ),
      body: Column(
        children: [
          Expanded(
            child: analyticsAsync.when(
              data: (state) {
                if (state.recentTransactions.isEmpty &&
                    state.totalIncome == 0 &&
                    state.totalExpense == 0) {
                  return EmptyDashboardView(
                    onAddTransaction: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddEditTransactionScreen(),
                        ),
                      );
                    },
                  );
                }

                final destinations = _buildDestinations(context);

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isTablet = constraints.maxWidth >= AdaptiveLayout.expandedBreakpoint;
                    if (!isTablet) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _KpiSummarySection(state: state),
                            const SizedBox(height: 12),
                            for (final dest in destinations) ...[
                              _AnalyticsDestinationCard(destination: dest),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      );
                    }

                    final useTwoColumns = constraints.maxWidth >= 1100;
                    return Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: AdaptiveDualPane(
                        primaryFlex: 4,
                        secondaryFlex: 7,
                        compactBuilder: (_) => const SizedBox.shrink(),
                        primary: SingleChildScrollView(
                          child: _KpiSummarySection(state: state),
                        ),
                        secondary: GridView.builder(
                          itemCount: destinations.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: useTwoColumns ? 2 : 1,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            mainAxisExtent: 92,
                          ),
                          itemBuilder: (context, index) =>
                              _AnalyticsDestinationCard(destination: destinations[index]),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const DashboardSkeleton(),
              error: (err, _) => Center(
                child: Text('Unable to load analytics: $err'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_AnalyticsDestination> _buildDestinations(BuildContext context) {
    void openScreen(Widget screen) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }

    return [
      _AnalyticsDestination(
        icon: Icons.favorite_border,
        title: 'Financial Health Score',
        subtitle: 'Personalized financial wellness, scores and strengths',
        onTap: () => openScreen(const FinancialHealthScreen()),
      ),
      _AnalyticsDestination(
        icon: Icons.auto_awesome_outlined,
        title: 'AI Insights',
        subtitle: 'Smart recommendations, forecasts and spending patterns',
        onTap: () => openScreen(const AIInsightsScreen()),
      ),
      _AnalyticsDestination(
        icon: Icons.timeline,
        title: 'Spending Trends',
        subtitle: 'Pattern detection, velocity and forecasting',
        onTap: () => openScreen(const SpendingTrendScreen()),
      ),
      _AnalyticsDestination(
        icon: Icons.description_outlined,
        title: 'Monthly Reports',
        subtitle: 'Monthly summaries, budget compliance and insights',
        onTap: () => openScreen(const MonthlyReportScreen()),
      ),
      _AnalyticsDestination(
        icon: Icons.summarize_outlined,
        title: 'Yearly Reports',
        subtitle: 'Annual summaries, YoY comparisons and long-term insights',
        onTap: () => openScreen(const YearlyReportScreen()),
      ),
      _AnalyticsDestination(
        icon: Icons.dashboard_customize_outlined,
        title: 'Custom Reports',
        subtitle: 'Dynamic builder workspace, filters and custom dashboards',
        onTap: () => openScreen(const CustomReportScreen()),
      ),
      _AnalyticsDestination(
        icon: Icons.calendar_month_outlined,
        title: 'Calendar Analytics',
        subtitle: 'Daily activity, heatmaps and timelines',
        onTap: () => openScreen(const CalendarAnalyticsScreen()),
      ),
    ];
  }
}

class _KpiSummarySection extends StatelessWidget {
  final AnalyticsState state;

  const _KpiSummarySection({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Net Worth or Balance ${AppFormatter.formatCurrency(state.totalBalance)}',
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Net Worth / Balance',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatter.formatCurrency(state.totalBalance),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Semantics(
                label: 'Income ${AppFormatter.formatCurrency(state.totalIncome)}',
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Income', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          AppFormatter.formatCurrency(state.totalIncome),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                label: 'Expense ${AppFormatter.formatCurrency(state.totalExpense)}',
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Expense', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          AppFormatter.formatCurrency(state.totalExpense),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          label: 'Savings ${AppFormatter.formatCurrency(state.savings)}',
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Savings', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatter.formatCurrency(state.savings),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnalyticsDestination {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AnalyticsDestination({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class _AnalyticsDestinationCard extends StatelessWidget {
  final _AnalyticsDestination destination;

  const _AnalyticsDestinationCard({required this.destination});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${destination.title}. ${destination.subtitle}',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            minVerticalPadding: 12,
            leading: Icon(destination.icon),
            title: Text(destination.title),
            subtitle: Text(
              destination.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: destination.onTap,
          ),
        ),
      ),
    );
  }
}
