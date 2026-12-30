import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fintrack/core/constants/routes.dart';
import 'package:fintrack/core/utils/date_range.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/accounts/presentation/screens/account_list_screen.dart';
import 'package:fintrack/features/accounts/presentation/screens/create_account_screen.dart';
import 'package:fintrack/features/transactions/presentation/screens/add_edit_transaction_screen.dart';
import 'package:fintrack/features/transactions/presentation/controllers/transaction_controller.dart';
import 'package:fintrack/features/home/domain/models/dashboard_model.dart';
import 'package:fintrack/features/home/domain/models/home_state.dart';
import 'package:fintrack/features/home/providers/home_provider.dart';
import 'package:fintrack/features/home/presentation/controllers/home_controller.dart';
import 'package:fintrack/core/utils/formatter.dart';
import 'package:fintrack/core/constants/colors.dart';
import 'package:fintrack/core/constants/app_categories.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/presentation/screens/transaction_details_screen.dart';
import 'package:fintrack/features/transactions/presentation/widgets/undo_delete_snackbar.dart';
import 'package:fintrack/features/home/presentation/widgets/app_navigation_drawer.dart';
import 'package:fintrack/shared/widgets/adaptive_layout.dart';
import 'package:fintrack/core/utils/translations.dart';
import 'package:fintrack/features/accounts/presentation/controllers/account_controller.dart';
import 'package:fintrack/core/services/permission_service.dart';
import 'package:fintrack/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:fintrack/features/budget/presentation/screens/budget_dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    DashboardTab(),
    AnalyticsScreen(),
    BudgetDashboardScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: Text('Home'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.analytics_outlined),
                      selectedIcon: Icon(Icons.analytics),
                      label: Text('Analytics'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.pie_chart_outline),
                      selectedIcon: Icon(Icons.pie_chart),
                      label: Text('Budgets'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: _pages,
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.analytics_outlined),
                selectedIcon: Icon(Icons.analytics),
                label: 'Analytics',
              ),
              NavigationDestination(
                icon: Icon(Icons.pie_chart_outline),
                selectedIcon: Icon(Icons.pie_chart),
                label: 'Budgets',
              ),
            ],
          ),
        );
      },
    );
  }
}

class DashboardTab extends ConsumerStatefulWidget {
  const DashboardTab({super.key});

  @override
  ConsumerState<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends ConsumerState<DashboardTab> {
  bool _hasCheckedPostFrame = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onInitialFrame());
  }

  Future<void> _onInitialFrame() async {
    if (_hasCheckedPostFrame || !mounted) return;
    _hasCheckedPostFrame = true;

    if (mounted) {
      await AppPermissionService.promptInitialPermissions(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeStateProvider);
    final homeController = ref.read(homeControllerProvider);
    final accountsAsync = ref.watch(accountsStreamProvider);

    return Scaffold(
      drawer: const AppNavigationDrawer(),
      appBar: accountsAsync.maybeWhen(
        data: (accounts) => accounts.isEmpty
            ? null
            : HomeAppBar(homeState: homeState, homeController: homeController),
        orElse: () => null,
      ),
      body: SafeArea(
        child: accountsAsync.when(
          data: (accounts) {
            if (accounts.isEmpty) {
              return EmptyAccountView();
            }
            return Column(
              children: [
                // Adaptive Dashboard Content: dual-pane on tablets/unfolded foldables,
                // single-column + sticky bottom actions on compact phones.
                Expanded(
                  child: AdaptiveDualPane(
                    primaryFlex: 5,
                    secondaryFlex: 7,
                    compactBuilder: (_) => Column(
                      children: [
                        Expanded(
                          child: RefreshIndicator.adaptive(
                            onRefresh: homeController.refreshDashboard,
                            child: CustomScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              slivers: [
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0,
                                      vertical: 8.0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        _AccountSwitcherWidget(
                                          currentAccount:
                                              homeState.dashboard?.currentAccount,
                                          accounts: accounts,
                                        ),
                                        const SizedBox(height: 16),
                                        const DateSection(),
                                        const SizedBox(height: 12),
                                        if (homeState.isLoading)
                                          const LoadingSkeleton()
                                        else if (homeState.error != null)
                                          ErrorStateView(
                                            errorMessage: homeState.error!,
                                            onRetry: homeController.refreshDashboard,
                                            onContinueOffline: () => ref
                                                .read(homeStateProvider.notifier)
                                                .clearError(),
                                          )
                                        else
                                          const OverviewCards(),
                                        const SizedBox(height: 16),
                                        _TransactionsHeaderRow(
                                          hasActiveFilter:
                                              homeState.selectedTypeFilter != null ||
                                                  homeState.selectedDateRange != null,
                                          onClearFilters:
                                              homeController.clearFilters,
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                    ),
                                  ),
                                ),
                                if (!homeState.isLoading && homeState.error == null)
                                  SliverPadding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0,
                                    ),
                                    sliver: TransactionListSection(
                                      transactions:
                                          homeState.dashboard?.recentTransactions ??
                                              [],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const BottomActionButtons(),
                      ],
                    ),
                    primary: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20.0, 12.0, 0.0, 12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _AccountSwitcherWidget(
                                  currentAccount:
                                      homeState.dashboard?.currentAccount,
                                  accounts: accounts,
                                ),
                                const SizedBox(height: 16),
                                const DateSection(),
                                const SizedBox(height: 12),
                                if (homeState.isLoading)
                                  const LoadingSkeleton()
                                else if (homeState.error != null)
                                  ErrorStateView(
                                    errorMessage: homeState.error!,
                                    onRetry: homeController.refreshDashboard,
                                    onContinueOffline: () => ref
                                        .read(homeStateProvider.notifier)
                                        .clearError(),
                                  )
                                else
                                  const OverviewCards(),
                              ],
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(left: 20.0, bottom: 12.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                            child: BottomActionButtons(),
                          ),
                        ),
                      ],
                    ),
                    secondary: RefreshIndicator.adaptive(
                      onRefresh: homeController.refreshDashboard,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(0.0, 12.0, 20.0, 8.0),
                              child: _TransactionsHeaderRow(
                                hasActiveFilter:
                                    homeState.selectedTypeFilter != null ||
                                        homeState.selectedDateRange != null,
                                onClearFilters: homeController.clearFilters,
                              ),
                            ),
                          ),
                          if (!homeState.isLoading && homeState.error == null)
                            SliverPadding(
                              padding: const EdgeInsets.only(right: 20.0, bottom: 20.0),
                              sliver: TransactionListSection(
                                transactions:
                                    homeState.dashboard?.recentTransactions ?? [],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () =>
              const Center(child: CircularProgressIndicator.adaptive()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }
}

// Custom Premium AppBar
class HomeAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final HomeState homeState;
  final HomeController homeController;

  const HomeAppBar({
    super.key,
    required this.homeState,
    required this.homeController,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBar(
      elevation: 0,
      centerTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.menu),
        onPressed: () {
          Scaffold.of(context).openDrawer();
        },
        tooltip: context.translate('open_navigation_drawer'),
      ),
      title: Text(
        context.translate('app_title'),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      actions: [
        // Add Button
        IconButton(
          onPressed: () {
            context.push(AppRoutes.createWallet);
          },
          icon: const Icon(Icons.add),
          tooltip: context.translate('add_account'),
        ),
        // Share Button
        IconButton(
          onPressed: () {
            if (homeState.dashboard?.currentAccount == null) return;
            _showShareBottomSheet(context, homeState.dashboard!);
          },
          icon: const Icon(Icons.share_outlined),
          tooltip: context.translate('share_report'),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  void _showShareBottomSheet(BuildContext context, DashboardModel dashboard) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.translate('export_account_data'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${context.translate('export_report_for')} ${dashboard.currentAccount?.name}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(100, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () async {
                      final rootNavigator = Navigator.of(context, rootNavigator: true);
                      final messenger = ScaffoldMessenger.of(context);
                      final walletName = dashboard.currentAccount?.name ?? 'Wallet';
                      final transactions = dashboard.recentTransactions;
                      Navigator.pop(context); // Dismiss bottom sheet cleanly first

                      BuildContext? dialogContext;
                      showDialog<void>(
                        context: rootNavigator.context,
                        barrierDismissible: false,
                        builder: (ctx) {
                          dialogContext = ctx;
                          return const PopScope(
                            canPop: false,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                      );
                      try {
                        await homeController.exportPdf(transactions, walletName);
                      } catch (e, stackTrace) {
                        debugPrint('PDF export failed: $e\n$stackTrace');
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Failed to export PDF: ${e.toString()}'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      } finally {
                        if (dialogContext != null && dialogContext!.mounted) {
                          Navigator.of(dialogContext!, rootNavigator: true).pop();
                        } else if (rootNavigator.canPop()) {
                          rootNavigator.pop();
                        }
                      }
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: Text(context.translate('pdf')),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(100, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(context);
                      await homeController.exportExcel(
                        dashboard.recentTransactions,
                      );
                    },
                    icon: const Icon(Icons.table_view),
                    label: Text(context.translate('excel')),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(100, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(context);
                      await homeController.exportCsv(
                        dashboard.recentTransactions,
                        dashboard.currentAccount?.name ?? 'Wallet',
                      );
                    },
                    icon: const Icon(Icons.text_snippet_outlined),
                    label: const Text('CSV'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// Sync Indicator Dot
class SyncIndicator extends StatelessWidget {
  final HomeSyncStatus status;

  const SyncIndicator({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    if (status == HomeSyncStatus.offline) {
      return const SizedBox.shrink();
    }

    Color color;
    String label;

    switch (status) {
      case HomeSyncStatus.synced:
        color = Colors.green;
        label = context.translate('synced');
        break;
      case HomeSyncStatus.syncing:
        color = Colors.blue;
        label = context.translate('syncing');
        break;
      case HomeSyncStatus.offline:
        return const SizedBox.shrink();
      case HomeSyncStatus.failed:
        color = Colors.red;
        label = context.translate('sync_failed');
        break;
    }

    return Tooltip(
      message: label,
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.4),
              spreadRadius: 2,
              blurRadius: 4,
            ),
          ],
        ),
      ),
    );
  }
}

// Date Filter Picker Section
class DateSection extends ConsumerWidget {
  const DateSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeController = ref.read(homeControllerProvider);
    final homeState = ref.watch(homeStateProvider);

    // Identify active period label if possible
    final start = homeState.selectedDateRange?.start;
    final end = homeState.selectedDateRange?.end;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.translate('overview'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  start != null && end != null
                      ? '${AppFormatter.formatDate(start)} - ${AppFormatter.formatDate(end)}'
                      : context.translate('current_month'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            IconButton(
              onPressed: () async {
                final currentRange = homeState.selectedDateRange;
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialDateRange: currentRange != null
                      ? DateTimeRange(start: currentRange.start, end: currentRange.end)
                      : null,
                );
                if (picked != null) {
                  homeController.setCustomDateRange(
                    DateRange(start: picked.start, end: picked.end),
                  );
                }
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 20),
              tooltip: context.translate('choose_date_range'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['today', 'yesterday', 'week', 'month', 'year'].map((
              periodKey,
            ) {
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ActionChip(
                  label: Text(context.translate(periodKey)),
                  onPressed: () => homeController.setFilterPeriod(periodKey),
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  surfaceTintColor: Colors.transparent,
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// Three Overview Cards: Income, Expense, Balance
class OverviewCards extends ConsumerWidget {
  const OverviewCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(homeStateProvider).dashboard;
    final selectedFilter = ref.watch(homeStateProvider).selectedTypeFilter;
    final controller = ref.read(homeControllerProvider);

    if (dashboard == null) return const SizedBox.shrink();

    return Row(
      children: [
        // Income Card (Green Theme)
        Expanded(
          child: CardWidget(
            title: context.translate('income'),
            amount: dashboard.income,
            count: dashboard.recentTransactions
                .where((tx) => tx.type == 'income')
                .length,
            color: AppColors.income,
            isActive: selectedFilter == 'income',
            onTap: () {
              controller.setTypeFilter(
                selectedFilter == 'income' ? null : 'income',
              );
            },
          ),
        ),
        const SizedBox(width: 8),

        // Expense Card (Red Theme)
        Expanded(
          child: CardWidget(
            title: context.translate('expense'),
            amount: dashboard.expense,
            count: dashboard.recentTransactions
                .where((tx) => tx.type == 'expense')
                .length,
            color: AppColors.expense,
            isActive: selectedFilter == 'expense',
            onTap: () {
              controller.setTypeFilter(
                selectedFilter == 'expense' ? null : 'expense',
              );
            },
          ),
        ),
        const SizedBox(width: 8),

        // Net Balance Card (Blue/Indigo theme)
        Expanded(
          child: CardWidget(
            title: context.translate('balance'),
            amount: dashboard.balance,
            count: dashboard.transactionCount,
            color: AppColors.primary,
            isActive: false,
            onTap: null, // Static overview card
          ),
        ),
      ],
    );
  }
}

// Helper Card Widget with Animated Counter
class CardWidget extends StatelessWidget {
  final String title;
  final double amount;
  final int count;
  final Color color;
  final bool isActive;
  final VoidCallback? onTap;

  const CardWidget({
    super.key,
    required this.title,
    required this.amount,
    required this.count,
    required this.color,
    required this.isActive,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: isActive
            ? color.withValues(alpha: 0.15)
            : theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? color : theme.colorScheme.outlineVariant,
          width: isActive ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(
              alpha: (theme.brightness == Brightness.dark) ? 0.2 : 0.02,
            ),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          // Animated Counter using TweenAnimationBuilder
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 250),
            tween: Tween<double>(end: amount),
            builder: (context, val, child) {
              return Text(
                AppFormatter.formatCurrency(val),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            '$count ${context.translate('txs')}',
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return Semantics(
        button: true,
        selected: isActive,
        label: '$title filter card, ${AppFormatter.formatCurrency(amount)}, $count transactions',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: cardContent,
          ),
        ),
      );
    }

    return Semantics(
      label: '$title overview, ${AppFormatter.formatCurrency(amount)}, $count transactions',
      child: cardContent,
    );
  }
}

class _TransactionsHeaderRow extends StatelessWidget {
  final bool hasActiveFilter;
  final VoidCallback onClearFilters;

  const _TransactionsHeaderRow({
    required this.hasActiveFilter,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          context.translate('transactions'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (hasActiveFilter)
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
            ),
            onPressed: onClearFilters,
            icon: const Icon(Icons.clear, size: 16),
            label: Text(
              context.translate('clear_filters'),
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }
}

// Transaction List Section (Custom items with transition animations)
class TransactionListSection extends ConsumerWidget {
  final List<TransactionEntity> transactions;

  const TransactionListSection({super.key, required this.transactions});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (transactions.isEmpty) {
      return SliverToBoxAdapter(child: const EmptyTransactionView());
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final tx = transactions[index];
        return TransactionTile(key: ValueKey(tx.uuid), transaction: tx);
      }, childCount: transactions.length),
    );
  }
}

class TransactionTile extends ConsumerWidget {
  final TransactionEntity transaction;

  const TransactionTile({super.key, required this.transaction});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIncome = transaction.type == 'income';

    final colorScheme = Theme.of(context).colorScheme;
    final primaryColor = isIncome ? colorScheme.primary : colorScheme.error;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      color: colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  TransactionDetailsScreen(transactionUuid: transaction.uuid),
            ),
          );
        },
        onLongPress: () => _showDeleteConfirmation(context, ref),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Row(
            children: [
              // Leading Category Icon
              CircleAvatar(
                backgroundColor: primaryColor.withValues(alpha: 0.1),
                child: Icon(
                  AppCategories.getIcon(transaction.category),
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),

              // Middle Section: Title, Category, Date & Time
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      transaction.title.isNotEmpty
                          ? transaction.title
                          : (transaction.description.isNotEmpty
                                ? transaction.description
                                : (transaction.category.isNotEmpty
                                      ? transaction.category
                                      : 'UPI')),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (transaction.title.isNotEmpty ||
                        transaction.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        transaction.category,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.secondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '${AppFormatter.formatDate(transaction.date)} • ${AppFormatter.formatTime(transaction.date)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Optional Attachment Indicator
              if (transaction.receiptUrl != null ||
                  transaction.receiptLocalPath != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Tooltip(
                    message: '1 ${context.translate('attachment')}',
                    child: Icon(
                      Icons.attach_file,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),

              // Amount Section
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${isIncome ? '+' : '-'}${AppFormatter.formatCurrency(transaction.amount)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Sync indicator at the bottom right of the amount
                  Icon(
                    transaction.isSynced ? Icons.cloud_done : Icons.cloud_queue,
                    size: 14,
                    color: transaction.isSynced
                        ? Colors.green
                        : colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(transactionControllerProvider);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteTransactionDialog(),
    );

    if (confirm == true) {
      await controller.deleteTransaction(transaction.uuid);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          UndoDeleteSnackBar(
            context: context,
            onUndo: () async {
              try {
                await controller.restoreTransaction(transaction.uuid);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Unable to restore transaction: $e'),
                    ),
                  );
                }
              }
            },
          ),
        );
      }
    }
  }
}

// Empty State View
class EmptyTransactionView extends StatelessWidget {
  const EmptyTransactionView({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 72,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              context.translate('no_transactions_yet'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              context.translate('empty_transactions_sub'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditTransactionScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: Text(context.translate('add_transaction')),
            ),
          ],
        ),
      ),
    );
  }
}

// Loading Skeleton
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          children: List.generate(3, (index) {
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4.0),
                height: 80,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        ...List.generate(3, (index) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 4.0),
            height: 60,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
          );
        }),
      ],
    );
  }
}

// Error state view
class ErrorStateView extends StatelessWidget {
  final String errorMessage;
  final VoidCallback onRetry;
  final VoidCallback? onContinueOffline;

  const ErrorStateView({
    super.key,
    required this.errorMessage,
    required this.onRetry,
    this.onContinueOffline,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              '${context.translate('something_went_wrong')}: $errorMessage',
              style: TextStyle(color: Colors.red.shade900),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: onRetry,
                  child: Text(context.translate('retry')),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onContinueOffline,
                  child: Text(context.translate('continue_offline')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Bottom Action Buttons (Widget-Style Income / Expense Bar)
class BottomActionButtons extends ConsumerWidget {
  const BottomActionButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentAccountUuid = ref.watch(currentAccountProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.widgetDarkBorder : AppColors.widgetBorder,
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.all(14.0),
      child: Row(
        children: [
          // Income Button (Widget Green #16A34A)
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(48, 48),
                elevation: 0,
                backgroundColor: AppColors.income,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddEditTransactionScreen(
                      initialType: 'income',
                      initialAccountId: currentAccountUuid,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.arrow_upward),
              label: Text(
                context.translate('income'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Expense Button (Widget Red #DC2626)
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(48, 48),
                elevation: 0,
                backgroundColor: AppColors.expense,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddEditTransactionScreen(
                      initialType: 'expense',
                      initialAccountId: currentAccountUuid,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.arrow_downward),
              label: Text(
                context.translate('expense'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyAccountView extends StatelessWidget {
  const EmptyAccountView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 72,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              'No Wallets Yet',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Text(
              'Create your first wallet to start tracking your finances.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CreateAccountScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: Text('Create Wallet'),
            ),
          ],
        ),
      ),
    );
  }
}

class DeleteTransactionDialog extends StatelessWidget {
  const DeleteTransactionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.translate('delete_transaction')),
      content: Text(context.translate('delete_transaction_confirmation')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.translate('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.translate('delete')),
        ),
      ],
    );
  }
}

class _AccountSwitcherWidget extends ConsumerWidget {
  final AccountEntity? currentAccount;
  final List<AccountEntity> accounts;

  const _AccountSwitcherWidget({
    required this.currentAccount,
    required this.accounts,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final accountName = currentAccount?.name ?? 'Select Wallet';

    return Material(
      color: theme.colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () =>
            _openAccountSwitcher(context, ref, accounts, currentAccount),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: theme.colorScheme.onSecondaryContainer,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  accountName,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAccountSwitcher(
    BuildContext context,
    WidgetRef ref,
    List<AccountEntity> accounts,
    AccountEntity? currentAccount,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return _AccountSwitcherBottomSheet(
          accounts: accounts,
          currentAccount: currentAccount,
        );
      },
    );
  }
}

class _AccountSwitcherBottomSheet extends ConsumerWidget {
  final List<AccountEntity> accounts;
  final AccountEntity? currentAccount;

  const _AccountSwitcherBottomSheet({
    required this.accounts,
    required this.currentAccount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final accountController = ref.read(accountControllerProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            Text(
              context.translate('accounts'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (accounts.length <= 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: Column(
                          children: [
                            const Text(
                              'Only one wallet available.',
                              style: TextStyle(fontWeight: FontWeight.w500),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const CreateAccountScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add New Wallet'),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: accounts.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final account = accounts[index];
                          final isSelected =
                              account.uuid == currentAccount?.uuid;
                          final color = Color(account.colorValue);

                          return ListTile(
                            leading: Icon(
                              isSelected ? Icons.check_circle : Icons.circle,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : color,
                              size: 20,
                            ),
                            title: Text(
                              account.name,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                            trailing: Text(
                              AppFormatter.formatCurrency(account.balance),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                              ),
                            ),
                            selected: isSelected,
                            onTap: () async {
                              await accountController.selectAccount(
                                account.uuid,
                              );
                              if (context.mounted) {
                                Navigator.pop(context);
                              }
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),
            // + Add Account Button
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateAccountScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: Text(
                context.translate('create_account'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            // Manage Accounts Button
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccountListScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.wallet_outlined),
              label: const Text(
                'Manage Wallets',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
