import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/utils/date_range.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/budget/providers/budget_provider.dart';
import 'package:fintrack/features/transactions/providers/transaction_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/home/domain/models/dashboard_model.dart';
import 'package:fintrack/features/home/domain/models/home_state.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';

class HomeStateNotifier extends StateNotifier<HomeState> {
  final Ref _ref;
  ProviderSubscription? _transactionsSubscription;
  ProviderSubscription? _accountsSubscription;
  ProviderSubscription? _syncSubscription;
  ProviderSubscription? _authSubscription;

  HomeStateNotifier(this._ref) : super(const HomeState(isLoading: true)) {
    _init();
  }

  Timer? _debounceTimer;

  void _scheduleLoadDashboardData() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 35), _loadDashboardData);
  }

  void _init() {
    // Listen to changes in the current account selection
    _ref.listen<AccountEntity?>(currentAccountModelProvider, (previous, next) {
      _loadDashboardData();
    }, fireImmediately: true);

    // Listen to the transactions stream to automatically update dashboard on database changes
    _transactionsSubscription = _ref.listen<AsyncValue<List<TransactionEntity>>>(
      transactionsStreamProvider,
      (previous, next) {
        _scheduleLoadDashboardData();
      },
    );

    // Listen to accounts stream to update dashboard if account balance changes
    _accountsSubscription = _ref.listen<AsyncValue<List<AccountEntity>>>(
      allAccountsStreamProvider,
      (previous, next) {
        _scheduleLoadDashboardData();
      },
    );

    // Listen to sync progress status and refresh dashboard when cloud sync completes
    _syncSubscription = _ref.listen<SyncState>(
      syncStatusProvider,
      (previous, next) {
        _updateSyncStatus();
        if (previous?.isSyncing == true && !next.isSyncing) {
          _ref.invalidate(budgetDashboardProvider);
          _scheduleLoadDashboardData();
        }
      },
    );

    // Reload dashboard and budgets seamlessly on auth login/logout
    _authSubscription = _ref.listen<AuthState>(
      authProvider,
      (previous, next) {
        if (previous?.status != next.status ||
            previous?.user?.id != next.user?.id) {
          _ref.invalidate(budgetDashboardProvider);
          _scheduleLoadDashboardData();
        }
      },
    );
  }

  void setDateRange(DateRange? range) {
    state = state.copyWith(selectedDateRange: range, clearDateRange: range == null);
    _loadDashboardData();
  }

  void setTypeFilter(String? type) {
    state = state.copyWith(selectedTypeFilter: type, clearTypeFilter: type == null);
    _loadDashboardData();
  }

  void setCategoryFilter(String? category) {
    state = state.copyWith(selectedCategoryFilter: category, clearCategoryFilter: category == null);
    _loadDashboardData();
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<void> _loadDashboardData() async {
    final currentAccount = _ref.read(currentAccountModelProvider);
    if (currentAccount == null) {
      state = state.copyWith(
        isLoading: false,
        dashboard: const DashboardModel(syncStatus: HomeSyncStatus.synced),
      );
      return;
    }

    if (state.dashboard == null) {
      state = state.copyWith(isLoading: true);
    }

    try {
      final repository = _ref.read(transactionRepositoryProvider);
      final allTransactions = await repository.getTransactions();

      // Filter by current account uuid
      final accountTxList = allTransactions.where((tx) => tx.accountId == currentAccount.uuid).toList();

      // Sort newest first
      accountTxList.sort((a, b) => b.date.compareTo(a.date));

      // Calculate totals for the selected period
      final now = DateTime.now();
      final DateRange activeRange = state.selectedDateRange ?? _getDefaultRangeForFilter(now);

      double incomeSum = 0.0;
      double expenseSum = 0.0;
      int filteredTxCount = 0;

      // Calculate total income/expense in the active range
      for (final tx in accountTxList) {
        final txDate = tx.date;
        if (!txDate.isBefore(activeRange.start) && !txDate.isAfter(activeRange.end)) {
          if (tx.type == 'income') {
            incomeSum += tx.amount;
          } else {
            expenseSum += tx.amount;
          }
          filteredTxCount++;
        }
      }

      // Calculate Opening Balance for the active range
      // Opening Balance = current balance - income (after range start) + expense (after range start)
      double subsequentIncome = 0.0;
      double subsequentExpense = 0.0;

      for (final tx in accountTxList) {
        if (tx.date.isAfter(activeRange.end)) {
          // Exclude transactions after the range completely
          if (tx.type == 'income') {
            subsequentIncome += tx.amount;
          } else {
            subsequentExpense += tx.amount;
          }
        }
      }

      // Also need to adjust for transactions within the active range itself because they are included in current account balance
      double rangeIncome = 0.0;
      double rangeExpense = 0.0;
      for (final tx in accountTxList) {
        if (!tx.date.isBefore(activeRange.start) && !tx.date.isAfter(activeRange.end)) {
          if (tx.type == 'income') {
            rangeIncome += tx.amount;
          } else {
            rangeExpense += tx.amount;
          }
        }
      }

      final openingBalance = currentAccount.balance - subsequentIncome - rangeIncome + subsequentExpense + rangeExpense;

      // Filter list shown in Dashboard (Recent transactions)
      // If a type filter is selected (Income/Expense card tapped), apply it
      final recentTx = accountTxList.where((tx) {
        // Date check
        if (tx.date.isBefore(activeRange.start) || tx.date.isAfter(activeRange.end)) {
          return false;
        }
        // Type filter check
        if (state.selectedTypeFilter != null && tx.type != state.selectedTypeFilter) {
          return false;
        }
        // Category filter check
        if (state.selectedCategoryFilter != null && tx.category != state.selectedCategoryFilter) {
          return false;
        }
        return true;
      }).toList();

      final syncStatus = _getCurrentHomeSyncStatus();

      final computedBalance = openingBalance + incomeSum - expenseSum;

      state = state.copyWith(
        isLoading: false,
        clearError: true,
        dashboard: DashboardModel(
          currentAccount: currentAccount,
          income: incomeSum,
          expense: expenseSum,
          balance: computedBalance,
          transactionCount: filteredTxCount,
          recentTransactions: recentTx,
          syncStatus: syncStatus,
        ),
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void _updateSyncStatus() {
    if (state.dashboard != null) {
      state = state.copyWith(
        dashboard: state.dashboard!.copyWith(
          syncStatus: _getCurrentHomeSyncStatus(),
        ),
      );
    }
  }

  HomeSyncStatus _getCurrentHomeSyncStatus() {
    final authState = _ref.read(authProvider);
    if (authState.status != AuthStatus.authenticated) {
      return HomeSyncStatus.synced;
    }
    final syncState = _ref.read(syncStatusProvider);
    if (syncState.isSyncing) {
      return HomeSyncStatus.syncing;
    }
    if (syncState.errorMessage != null) {
      return HomeSyncStatus.failed;
    }
    return HomeSyncStatus.synced;
  }

  DateRange _getDefaultRangeForFilter(DateTime now) {
    // Default to Month range (from start of current month to end of current month)
    final start = DateTime(now.year, now.month, 1);
    final nextMonth = now.month == 12 ? 1 : now.month + 1;
    final nextMonthYear = now.month == 12 ? now.year + 1 : now.year;
    final end = DateTime(nextMonthYear, nextMonth, 1).subtract(const Duration(milliseconds: 1));
    return DateRange(start: start, end: end);
  }

  DateRange getRangeForPeriod(String period) {
    final now = DateTime.now();
    DateTime start;
    DateTime end;

    switch (period.toLowerCase()) {
      case 'today':
        start = DateTime(now.year, now.month, now.day);
        end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
        break;
      case 'yesterday':
        final yesterday = now.subtract(const Duration(days: 1));
        start = DateTime(yesterday.year, yesterday.month, yesterday.day);
        end = DateTime(yesterday.year, yesterday.month, yesterday.day, 23, 59, 59, 999);
        break;
      case 'week':
        // Start of current week (assuming Monday as start)
        final daysToSubtract = now.weekday - 1;
        final monday = now.subtract(Duration(days: daysToSubtract));
        start = DateTime(monday.year, monday.month, monday.day);
        final sunday = monday.add(const Duration(days: 6));
        end = DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59, 999);
        break;
      case 'month':
        start = DateTime(now.year, now.month, 1);
        final nextMonth = now.month == 12 ? 1 : now.month + 1;
        final nextMonthYear = now.month == 12 ? now.year + 1 : now.year;
        end = DateTime(nextMonthYear, nextMonth, 1).subtract(const Duration(milliseconds: 1));
        break;
      case 'year':
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year, 12, 31, 23, 59, 59, 999);
        break;
      default:
        return _getDefaultRangeForFilter(now);
    }

    return DateRange(start: start, end: end);
  }

  Future<void> refreshDashboard() async {
    // Invalidate streams and trigger sync
    _ref.invalidate(transactionsStreamProvider);
    _ref.invalidate(accountsStreamProvider);
    _ref.invalidate(allAccountsStreamProvider);
    await _ref.read(syncStatusProvider.notifier).triggerSync();
    await _loadDashboardData();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _transactionsSubscription?.close();
    _accountsSubscription?.close();
    _syncSubscription?.close();
    _authSubscription?.close();
    super.dispose();
  }
}

final homeStateProvider = StateNotifierProvider<HomeStateNotifier, HomeState>((ref) {
    return HomeStateNotifier(ref);
  },
);
