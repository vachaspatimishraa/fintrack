import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_snapshot_service.dart';
import 'package:fintrack/features/home_widgets/data/services/widget_transaction_ingestor.dart';
import 'package:fintrack/features/home_widgets/domain/repositories/home_widget_repository.dart';
import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';

class HomeWidgetRepositoryImpl implements HomeWidgetRepository {
  final WidgetSnapshotService _snapshotService;
  final WidgetTransactionIngestor _ingestor;

  HomeWidgetRepositoryImpl({
    required WidgetSnapshotService snapshotService,
    required WidgetTransactionIngestor ingestor,
  })  : _snapshotService = snapshotService,
        _ingestor = ingestor;

  @override
  Future<void> syncWalletsSnapshot(
    List<AccountEntity> accounts, {
    String currencySymbol = '₹',
  }) {
    return _snapshotService.writeWalletsSnapshot(
      accounts,
      currencySymbol: currencySymbol,
    );
  }

  @override
  Future<void> syncCategoriesSnapshot(List<CategoryEntity> categories) {
    return _snapshotService.writeCategoriesSnapshot(categories);
  }

  @override
  Future<void> syncThemeSnapshot({
    required String themeMode,
    required bool amoledMode,
  }) {
    return _snapshotService.writeThemeSnapshot(
      themeMode: themeMode,
      amoledMode: amoledMode,
    );
  }

  @override
  Future<int> flushPendingWidgetTransactions() {
    return _ingestor.flushPending();
  }

  @override
  Future<void> refreshNativeWidgets() {
    return _snapshotService.refreshWidgets();
  }
}
