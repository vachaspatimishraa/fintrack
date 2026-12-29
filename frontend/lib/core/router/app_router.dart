import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/splash/presentation/screens/splash_screen.dart';
import 'package:fintrack/features/auth/presentation/screens/login_screen.dart';
import 'package:fintrack/features/home/presentation/screens/home_screen.dart';
import 'package:fintrack/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:fintrack/features/accounts/presentation/screens/create_account_screen.dart';
import 'package:fintrack/features/accounts/presentation/screens/account_list_screen.dart';
import 'package:fintrack/features/transactions/presentation/screens/transactions_screen.dart';
import 'package:fintrack/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:fintrack/features/budget/presentation/screens/budget_dashboard_screen.dart';
import 'package:fintrack/features/goals/presentation/screens/goals_screen.dart';
import 'package:fintrack/features/reports/presentation/screens/report_history_screen.dart';
import 'package:fintrack/features/settings/presentation/screens/settings_screen.dart';
import 'package:fintrack/core/constants/routes.dart';
import 'package:fintrack/core/router/route_names.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = ref.watch(routerRefreshListenableProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: listenable,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final status = authState.status;
      final matchedLocation = state.matchedLocation;
      final isLoggingIn = matchedLocation == AppRoutes.login;
      final isSplashing = matchedLocation == AppRoutes.splash;
      final isOnboarding = matchedLocation == AppRoutes.onboarding;

      if (status == AuthStatus.loading) {
        return null;
      }

      if (status == AuthStatus.unauthenticated || status == AuthStatus.error) {
        if (!isLoggingIn && !isOnboarding && !isSplashing) {
          return AppRoutes.login;
        }
      }

      if (status == AuthStatus.authenticated) {
        if (isLoggingIn || isOnboarding) {
          return AppRoutes.home;
        }
      } else if (status == AuthStatus.guest) {
        if (isOnboarding) {
          return AppRoutes.home;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: RouteNames.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: RouteNames.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.createWallet,
        name: RouteNames.createWallet,
        builder: (context, state) => const CreateAccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.transactions,
        name: RouteNames.transactions,
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.accounts,
        name: RouteNames.accounts,
        builder: (context, state) => const AccountListScreen(),
      ),
      GoRoute(
        path: AppRoutes.analytics,
        name: RouteNames.analytics,
        builder: (context, state) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: AppRoutes.budgets,
        name: RouteNames.budgets,
        builder: (context, state) => const BudgetDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.goals,
        name: RouteNames.goals,
        builder: (context, state) => const GoalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.reports,
        name: RouteNames.reports,
        builder: (context, state) => const ReportHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: RouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});

final routerRefreshListenableProvider = Provider<GoRouterRefreshListenable>((ref) {
  return GoRouterRefreshListenable(ref);
});

class GoRouterRefreshListenable extends ChangeNotifier {
  GoRouterRefreshListenable(Ref ref) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.status != next.status) {
        notifyListeners();
      }
    });
  }
}
