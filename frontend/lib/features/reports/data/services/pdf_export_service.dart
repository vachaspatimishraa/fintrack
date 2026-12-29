import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:fintrack/features/reports/data/services/export_service_helper.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/reports/domain/utils/export_optimizer.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

/// Generates PDF statement exports on a background isolate and logs history metadata.
class PDFExportService {
  static const int maxFileSizeBytes = ExportServiceHelper.maxFileSizeBytes;

  final ReportHistoryRepository? _historyRepository;

  PDFExportService([this._historyRepository]);

  static Future<Uint8List> _buildPdfBytes(Map<String, dynamic> input) async {
    final title = input['title'] as String;
    final rows = (input['rows'] as List).cast<Map<String, dynamic>>();
    final pdf = pw.Document();

    double totalIncome = 0;
    double totalExpense = 0;
    for (final row in rows) {
      final amount = (row['amount'] as num).toDouble();
      if (row['type'] == 'income') {
        totalIncome += amount;
      } else {
        totalExpense += amount;
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          pw.Header(level: 0, text: 'FinTrack — $title'),
          pw.SizedBox(height: 12),
          pw.Text('Total Income: ${totalIncome.toStringAsFixed(2)}'),
          pw.Text('Total Expense: ${totalExpense.toStringAsFixed(2)}'),
          pw.Text('Net Balance: ${(totalIncome - totalExpense).toStringAsFixed(2)}'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Category', 'Title', 'Type', 'Amount'],
            data: rows
                .map(
                  (r) => [
                    r['date'] as String,
                    r['category'] as String,
                    r['title'] as String,
                    (r['type'] as String).toUpperCase(),
                    (r['amount'] as num).toStringAsFixed(2),
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  Future<File> exportTransactions(
    List<TransactionEntity> transactions, {
    String title = 'Financial Statement',
    String ownerId = 'local',
    String? accountId,
    String? accountName,
    bool share = false,
  }) async {
    final rows = ExportServiceHelper.mapTransactionsToExportRows(transactions);
    final bytes = await ExportOptimizer.runInBackground(
      'pdf_export',
      _buildPdfBytes,
      {'title': title, 'rows': rows},
    );

    return ExportServiceHelper.finalizeExport(
      bytes: bytes,
      expectedExtension: '.pdf',
      exportFormat: 'PDF',
      reportType: 'Statement',
      template: 'Standard',
      title: title,
      ownerId: ownerId,
      pageCount: (rows.length / 25).ceil().clamp(1, 999),
      share: share,
      filtersApplied: {
        if (accountId != null && accountId.isNotEmpty) 'accountId': accountId,
        if (accountName != null && accountName.isNotEmpty) 'accountName': accountName,
      },
      historyRepository: _historyRepository,
    );
  }
}
