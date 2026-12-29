import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';

/// Pure Dart contract synchronizing local wallets/categories with home-screen widgets
/// and flushing queued widget transactions offline-first.
abstract class HomeWidgetRepository {
  Future<void> syncWalletsSnapshot(
    List<AccountEntity> accounts, {
    String currencySymbol = '₹',
  });

  Future<void> syncCategoriesSnapshot(List<CategoryEntity> categories);

  Future<void> syncThemeSnapshot({
    required String themeMode,
    required bool amoledMode,
  });

  Future<int> flushPendingWidgetTransactions();

  Future<void> refreshNativeWidgets();
}
