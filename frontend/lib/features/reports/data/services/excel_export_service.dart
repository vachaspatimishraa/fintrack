import 'dart:io';
import 'dart:typed_data';
import 'package:excel/excel.dart' as xl;
import 'package:fintrack/features/reports/data/services/export_service_helper.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/reports/domain/utils/export_optimizer.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

/// Generates Excel (.xlsx) transaction exports on a background isolate and logs history metadata.
class ExcelExportService {
  static const int maxFileSizeBytes = ExportServiceHelper.maxFileSizeBytes;

  final ReportHistoryRepository? _historyRepository;

  ExcelExportService([this._historyRepository]);

  static Uint8List _buildExcelBytes(List<Map<String, dynamic>> rows) {
    final excel = xl.Excel.createExcel();
    final sheet = excel['Sheet1'];
    sheet.appendRow([
      xl.TextCellValue('Date'),
      xl.TextCellValue('Category'),
      xl.TextCellValue('Title'),
      xl.TextCellValue('Type'),
      xl.TextCellValue('Amount'),
    ]);

    for (final r in rows) {
      sheet.appendRow([
        xl.TextCellValue(r['date'] as String),
        xl.TextCellValue(r['category'] as String),
        xl.TextCellValue(r['title'] as String),
        xl.TextCellValue((r['type'] as String).toUpperCase()),
        xl.DoubleCellValue((r['amount'] as num).toDouble()),
      ]);
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  Future<File> exportTransactions(
    List<TransactionEntity> transactions, {
    String title = 'FinTrack Transactions',
    String ownerId = 'local',
    String? accountId,
    String? accountName,
    bool share = false,
  }) async {
    final rows = ExportServiceHelper.mapTransactionsToExportRows(transactions);
    final bytes = await ExportOptimizer.runInBackground(
      'excel_export',
      _buildExcelBytes,
      rows,
    );

    return ExportServiceHelper.finalizeExport(
      bytes: bytes,
      expectedExtension: '.xlsx',
      exportFormat: 'Excel',
      reportType: 'Spreadsheet',
      template: 'Tabular',
      title: title,
      ownerId: ownerId,
      pageCount: 1,
      share: share,
      filtersApplied: {
        if (accountId != null && accountId.isNotEmpty) 'accountId': accountId,
        if (accountName != null && accountName.isNotEmpty) 'accountName': accountName,
      },
      historyRepository: _historyRepository,
    );
  }
}
