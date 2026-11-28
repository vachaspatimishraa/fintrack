import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/analytics/domain/entities/monthly_report_data.dart';
import 'package:fintrack/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/reports/data/services/csv_export_service.dart';
import 'package:fintrack/features/reports/data/services/excel_export_service.dart';
import 'package:fintrack/features/reports/data/services/pdf_export_service.dart';
import 'package:fintrack/features/reports/providers/report_history_provider.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

class MonthlyReportController {
  final AnalyticsRepository _repository;
  final Ref ref;

  MonthlyReportController(this._repository, this.ref);

  DateTime previousMonth(DateTime monthAnchor) {
    return DateTime(monthAnchor.year, monthAnchor.month - 1, 1);
  }

  DateTime nextMonth(DateTime monthAnchor) {
    return DateTime(monthAnchor.year, monthAnchor.month + 1, 1);
  }

  DateTime currentMonth() => DateTime.now();

  String monthLabel(DateTime monthAnchor) {
    return '${_monthName(monthAnchor.month)} ${monthAnchor.year}';
  }

  List<String> recommendations(MonthlyReport report) {
    return report.recommendations;
  }

  AnalyticsRepository get repository => _repository;

  String _monthName(int month) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return names[month - 1];
  }

  String get _ownerId => ref.read(authProvider).user?.id ?? 'local';

  List<TransactionEntity> _timelineTransactions(MonthlyReport report) {
    return report.timeline
        .map(
          (item) => TransactionEntity(
            uuid: item.id,
            type: item.type,
            category: item.category,
            amount: item.amount,
            title: item.title,
            date: item.date,
          ),
        )
        .toList();
  }

  // Export handlers
  Future<bool> exportPDF(MonthlyReport report, {bool share = true}) async {
    try {
      final historyRepo = ref.read(reportHistoryRepositoryProvider);
      final accountId = ref.read(currentAccountProvider);
      final accountName = ref.read(currentAccountModelProvider)?.name;
      final label = monthLabel(report.monthStart);
      final pdfService = PDFExportService(historyRepo);
      await pdfService.exportTransactions(
        _timelineTransactions(report),
        title: 'Monthly Report — $label',
        ownerId: _ownerId,
        accountId: accountId,
        accountName: accountName,
        share: share,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> exportExcel(MonthlyReport report, {bool share = true}) async {
    try {
      final historyRepo = ref.read(reportHistoryRepositoryProvider);
      final accountId = ref.read(currentAccountProvider);
      final accountName = ref.read(currentAccountModelProvider)?.name;
      final label = monthLabel(report.monthStart);
      final excelService = ExcelExportService(historyRepo);
      await excelService.exportTransactions(
        _timelineTransactions(report),
        title: 'Monthly Report — $label',
        ownerId: _ownerId,
        accountId: accountId,
        accountName: accountName,
        share: share,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> exportCSV(MonthlyReport report, {bool share = true}) async {
    try {
      final historyRepo = ref.read(reportHistoryRepositoryProvider);
      final accountId = ref.read(currentAccountProvider);
      final accountName = ref.read(currentAccountModelProvider)?.name;
      final label = monthLabel(report.monthStart);
      final csvService = CsvExportService(historyRepo);
      await csvService.exportTransactions(
        _timelineTransactions(report),
        title: 'Monthly CSV — $label',
        ownerId: _ownerId,
        accountId: accountId,
        accountName: accountName,
        share: share,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> shareReport(MonthlyReport report) async {
    return exportPDF(report, share: true);
  }

  Future<bool> printReport(MonthlyReport report) async {
    return exportPDF(report, share: true);
  }
}
