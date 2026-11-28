import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/home_widgets/data/repositories/home_widget_repository_impl.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_snapshot_service.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_transaction_ingestor.dart';
import 'package:fintrack/features/home_widgets/domain/repositories/home_widget_repository.dart';
import 'package:fintrack/features/settings/domain/entities/currency_entity.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/transactions/providers/transaction_provider.dart';

final widgetSnapshotServiceProvider = Provider<WidgetSnapshotService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return WidgetSnapshotService(prefs);
});

final widgetTransactionIngestorProvider = Provider<WidgetTransactionIngestor>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final transactionRepo = ref.watch(transactionRepositoryProvider);
  final accountRepo = ref.watch(accountRepositoryProvider);
  final snapshotService = ref.watch(widgetSnapshotServiceProvider);
  return WidgetTransactionIngestor(
    prefs: prefs,
    transactionRepository: transactionRepo,
    accountRepository: accountRepo,
    snapshotService: snapshotService,
  );
});

final homeWidgetRepositoryProvider = Provider<HomeWidgetRepository>((ref) {
  final snapshotService = ref.watch(widgetSnapshotServiceProvider);
  final ingestor = ref.watch(widgetTransactionIngestorProvider);
  return HomeWidgetRepositoryImpl(
    snapshotService: snapshotService,
    ingestor: ingestor,
  );
});

/// Keeps Android home-screen widgets synchronized with local wallets and the app's
/// exact ordered category list from Isar, and handles direct flushes on the live engine.
final homeWidgetSyncCoordinatorProvider = Provider<void>((ref) {
  final repo = ref.watch(homeWidgetRepositoryProvider);
  final categoryRepo = ref.watch(categoryRepositoryProvider);
  final settings = ref.watch(settingsProvider).value;
  final currencyCode = settings?.currency ?? 'INR';
  final currencySymbol = CurrencyEntity.supportedCurrencies
      .firstWhere(
        (c) => c.code == currencyCode,
        orElse: () => CurrencyEntity.supportedCurrencies.first,
      )
      .symbol;

  const channel = MethodChannel('com.fintrack.app/home_widgets');
  channel.setMethodCallHandler((call) async {
    if (call.method == 'flushPendingWidgetTransactions') {
      return await repo.flushPendingWidgetTransactions();
    }
    return null;
  });

  // Trigger deduplication / seeding once cleanly at startup.
  Future.microtask(() async {
    final normalized = await categoryRepo.getCategories();
    await repo.syncCategoriesSnapshot(normalized);
  });

  ref.listen(settingsProvider, (_, next) {
    final activeSettings = next.valueOrNull;
    if (activeSettings != null) {
      repo.syncThemeSnapshot(
        themeMode: activeSettings.themeMode,
        amoledMode: activeSettings.amoledMode,
      );
    }
  }, fireImmediately: true);

  ref.listen(accountsStreamProvider, (_, next) {
    final accounts = next.valueOrNull;
    if (accounts != null) {
      repo.syncWalletsSnapshot(accounts, currencySymbol: currencySymbol);
    }
  }, fireImmediately: true);

  ref.listen(categoriesStreamProvider, (_, next) async {
    final categories = next.valueOrNull;
    if (categories == null || categories.isEmpty) return;
    await repo.syncCategoriesSnapshot(categories);
  }, fireImmediately: true);
});
