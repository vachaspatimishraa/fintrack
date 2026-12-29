import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/utils/date_range.dart';
import 'package:fintrack/features/home/providers/home_provider.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/reports/data/services/pdf_export_service.dart';
import 'package:fintrack/features/reports/data/services/excel_export_service.dart';
import 'package:fintrack/features/reports/data/services/csv_export_service.dart';
import 'package:fintrack/features/reports/providers/report_history_provider.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';

class HomeController {
  final Ref _ref;

  HomeController(this._ref);

  void switchAccount(String uuid) {
    _ref.read(currentAccountProvider.notifier).selectAccount(uuid);
  }

  void setFilterPeriod(String period) {
    final notifier = _ref.read(homeStateProvider.notifier);
    final range = notifier.getRangeForPeriod(period);
    notifier.setDateRange(range);
  }

  void setCustomDateRange(DateRange range) {
    _ref.read(homeStateProvider.notifier).setDateRange(range);
  }

  void setTypeFilter(String? type) {
    _ref.read(homeStateProvider.notifier).setTypeFilter(type);
  }

  void setCategoryFilter(String? category) {
    _ref.read(homeStateProvider.notifier).setCategoryFilter(category);
  }

  void clearFilters() {
    final notifier = _ref.read(homeStateProvider.notifier);
    notifier.setDateRange(null);
    notifier.setTypeFilter(null);
    notifier.setCategoryFilter(null);
  }

  Future<void> refreshDashboard() async {
    await _ref.read(homeStateProvider.notifier).refreshDashboard();
  }

  String get _ownerId => _ref.read(authProvider).user?.id ?? 'local';

  Future<void> exportPdf(List<TransactionEntity> transactions, String accountName) async {
    final historyRepo = _ref.read(reportHistoryRepositoryProvider);
    final accountId = _ref.read(currentAccountProvider);
    final pdfService = PDFExportService(historyRepo);
    await pdfService.exportTransactions(
      transactions,
      title: 'Report: $accountName',
      ownerId: _ownerId,
      accountId: accountId,
      accountName: accountName,
      share: true,
    );
  }

  Future<void> exportExcel(List<TransactionEntity> transactions) async {
    final historyRepo = _ref.read(reportHistoryRepositoryProvider);
    final accountId = _ref.read(currentAccountProvider);
    final accountName = _ref.read(currentAccountModelProvider)?.name;
    final excelService = ExcelExportService(historyRepo);
    await excelService.exportTransactions(
      transactions,
      title: accountName != null ? 'Transactions: $accountName' : 'FinTrack Transactions',
      ownerId: _ownerId,
      accountId: accountId,
      accountName: accountName,
      share: true,
    );
  }

  Future<void> exportCsv(List<TransactionEntity> transactions, String accountName) async {
    final historyRepo = _ref.read(reportHistoryRepositoryProvider);
    final accountId = _ref.read(currentAccountProvider);
    final csvService = CsvExportService(historyRepo);
    await csvService.exportTransactions(
      transactions,
      title: 'CSV: $accountName',
      ownerId: _ownerId,
      accountId: accountId,
      accountName: accountName,
      share: true,
    );
  }
}

final homeControllerProvider = Provider<HomeController>((ref) {
  return HomeController(ref);
});
