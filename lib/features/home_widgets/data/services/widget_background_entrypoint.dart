import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/core/config/supabase_config_service.dart';
import 'package:fintrack/core/database/isar_initialization_service.dart';
import 'package:fintrack/core/network/connectivity_service.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/features/accounts/data/datasources/local/account_local_datasource.dart';
import 'package:fintrack/features/accounts/data/datasources/remote/account_remote_datasource.dart';
import 'package:fintrack/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_snapshot_service.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_transaction_ingestor.dart';
import 'package:fintrack/features/transactions/data/datasources/local/transaction_local_datasource.dart';
import 'package:fintrack/features/transactions/data/datasources/remote/transaction_remote_datasource.dart';
import 'package:fintrack/features/transactions/data/repositories/transaction_repository_impl.dart';

/// Headless background Dart entrypoint launched by Android `WidgetBackgroundWorker`
/// so quick-add home screen widget saves commit to Isar without opening the app UI.
@pragma('vm:entry-point')
Future<void> widgetBackgroundEntrypoint() async {
  WidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.fintrack.app/home_widgets');

  try {
    final prefs = await SharedPreferences.getInstance();
    final isarService = IsarInitializationService();
    await isarService.initialize();
    final isar = isarService.isar;

    final supabase = SupabaseConfigService.clientOrNull;
    final syncService = SyncService(
      isar: isar,
      connectivity: ConnectivityService(),
    );

    final transactionRepository = TransactionRepositoryImpl(
      localDatasource: TransactionLocalDatasource(isar),
      remoteDatasource: TransactionRemoteDataSource(supabase),
      syncService: syncService,
      supabase: supabase,
      isar: isar,
    );

    final accountRepository = AccountRepositoryImpl(
      localDatasource: AccountLocalDatasource(isar),
      remoteDatasource: AccountRemoteDataSource(supabase),
      syncService: syncService,
      supabase: supabase,
    );

    final snapshotService = WidgetSnapshotService(prefs);
    final ingestor = WidgetTransactionIngestor(
      prefs: prefs,
      transactionRepository: transactionRepository,
      accountRepository: accountRepository,
      snapshotService: snapshotService,
    );

    await ingestor.flushPending();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Headless widget commit error: $e');
    }
  } finally {
    try {
      await channel.invokeMethod<void>('notifyBackgroundSyncComplete');
    } catch (_) {
      // Ignore if host engine already closed.
    }
  }
}
