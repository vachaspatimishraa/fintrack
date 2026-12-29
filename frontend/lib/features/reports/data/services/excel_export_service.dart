import 'dart:io';
import 'dart:typed_data';
import 'package:excel/excel.dart' as xl;
import 'package:fintrack/features/reports/data/services/export_service_helper.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/reports/domain/utils/export_optimizer.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

/// Generates clean, logo-free Excel (.xlsx) transaction exports with app name,
/// wallet name, generation date, and summary totals.
class ExcelExportService {
  static const int maxFileSizeBytes = ExportServiceHelper.maxFileSizeBytes;

  final ReportHistoryRepository? _historyRepository;

  ExcelExportService([this._historyRepository]);

  static String _formatGeneratedAt(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  static Uint8List _buildExcelBytes(Map<String, dynamic> input) {
    final title = input['title'] as String;
    final walletName = input['walletName'] as String;
    final generatedAt = input['generatedAt'] as String;
    final rows = (input['rows'] as List).cast<Map<String, dynamic>>();

    final excel = xl.Excel.createExcel();
    final sheetName = 'Transactions';
    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];

    // Clean metadata block
    sheet.appendRow([xl.TextCellValue('App'), xl.TextCellValue('FinTrack')]);
    sheet.appendRow([xl.TextCellValue('Report'), xl.TextCellValue(title)]);
    sheet.appendRow([xl.TextCellValue('Wallet'), xl.TextCellValue(walletName)]);
    sheet.appendRow([xl.TextCellValue('Generated'), xl.TextCellValue(generatedAt)]);
    sheet.appendRow([xl.TextCellValue('')]);

    // Table header
    final headerStyle = xl.CellStyle(
      bold: true,
      backgroundColorHex: xl.ExcelColor.fromHexString('#0F172A'),
      fontColorHex: xl.ExcelColor.fromHexString('#FFFFFF'),
    );
    final headers = ['Date', 'Category', 'Title', 'Payment Method', 'Type', 'Amount', 'Notes'];
    sheet.appendRow(headers.map((h) => xl.TextCellValue(h)).toList());
    final headerRowIndex = sheet.maxRows - 1;
    for (var col = 0; col < headers.length; col++) {
      sheet
          .cell(xl.CellIndex.indexByColumnRow(columnIndex: col, rowIndex: headerRowIndex))
          .cellStyle = headerStyle;
    }

    double totalIncome = 0;
    double totalExpense = 0;
    for (final r in rows) {
      final amount = (r['amount'] as num).toDouble();
      if (r['type'] == 'income') {
        totalIncome += amount;
      } else {
        totalExpense += amount;
      }
      sheet.appendRow([
        xl.TextCellValue(r['date'] as String),
        xl.TextCellValue(r['category'] as String),
        xl.TextCellValue(r['title'] as String),
        xl.TextCellValue((r['paymentMethod'] as String?) ?? ''),
        xl.TextCellValue((r['type'] as String).toUpperCase()),
        xl.DoubleCellValue(amount),
        xl.TextCellValue((r['description'] as String?) ?? ''),
      ]);
    }

    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow([xl.TextCellValue('Total Income'), xl.DoubleCellValue(totalIncome)]);
    sheet.appendRow([xl.TextCellValue('Total Expense'), xl.DoubleCellValue(totalExpense)]);
    sheet.appendRow([xl.TextCellValue('Net Balance'), xl.DoubleCellValue(totalIncome - totalExpense)]);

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
    final walletName =
        (accountName != null && accountName.trim().isNotEmpty) ? accountName.trim() : 'All Wallets';
    final generatedAt = _formatGeneratedAt(DateTime.now());

    final bytes = await ExportOptimizer.runInBackground(
      'excel_export',
      _buildExcelBytes,
      {
        'title': title,
        'walletName': walletName,
        'generatedAt': generatedAt,
        'rows': rows,
      },
    );

    return ExportServiceHelper.finalizeExport(
      bytes: bytes,
      expectedExtension: '.xlsx',
      exportFormat: 'Excel',
      reportType: 'Spreadsheet',
      template: 'Clean Statement',
      title: title,
      ownerId: ownerId,
      pageCount: 1,
      share: share,
      filtersApplied: {
        if (accountId != null && accountId.isNotEmpty) 'accountId': accountId,
        'accountName': walletName,
      },
      historyRepository: _historyRepository,
    );
  }
}
