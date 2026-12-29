import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:fintrack/features/reports/data/services/export_service_helper.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/reports/domain/utils/export_optimizer.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

/// Generates clean, logo-free, shareable PDF statements on a background isolate.
class PDFExportService {
  static const int maxFileSizeBytes = ExportServiceHelper.maxFileSizeBytes;

  final ReportHistoryRepository? _historyRepository;

  PDFExportService([this._historyRepository]);

  static String _formatAmount(double amount) => amount.toStringAsFixed(2);

  static String _formatGeneratedAt(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  static Future<Uint8List> _buildPdfBytes(Map<String, dynamic> input) async {
    final title = (input['title'] as String?)?.trim().isNotEmpty == true
        ? input['title'] as String
        : 'Financial Statement';
    final walletName = (input['walletName'] as String?)?.trim().isNotEmpty == true
        ? input['walletName'] as String
        : 'All Wallets';
    final generatedAt = input['generatedAt'] as String;
    final rows = (input['rows'] as List).cast<Map<String, dynamic>>();

    final pdf = pw.Document(title: title, author: 'FinTrack');

    final accent = PdfColor.fromInt(0xFF098253);
    final slate = PdfColor.fromInt(0xFF0F172A);
    final muted = PdfColor.fromInt(0xFF475569);
    final border = PdfColor.fromInt(0xFFE2E8F0);
    final zebra = PdfColor.fromInt(0xFFF8FAFC);
    final incomeColor = PdfColor.fromInt(0xFF15803D);
    final expenseColor = PdfColor.fromInt(0xFFB91C1C);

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
    final netBalance = totalIncome - totalExpense;

    pw.Widget summaryItem(String label, String value, PdfColor valueColor) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: zebra,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: border, width: 0.8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: pw.TextStyle(fontSize: 8.5, color: muted, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                value,
                style: pw.TextStyle(fontSize: 13, color: valueColor, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        header: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'FinTrack',
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: accent),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    title,
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: slate),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Wallet: $walletName', style: pw.TextStyle(fontSize: 9, color: slate)),
                  pw.SizedBox(height: 2),
                  pw.Text('Generated: $generatedAt', style: pw.TextStyle(fontSize: 8.5, color: muted)),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.6)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'FinTrack  |  $walletName  |  ${rows.length} transactions',
                style: pw.TextStyle(fontSize: 8, color: muted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: muted),
              ),
            ],
          ),
        ),
        build: (_) => [
          pw.Row(
            children: [
              summaryItem('TOTAL INCOME', _formatAmount(totalIncome), incomeColor),
              pw.SizedBox(width: 8),
              summaryItem('TOTAL EXPENSE', _formatAmount(totalExpense), expenseColor),
              pw.SizedBox(width: 8),
              summaryItem(
                'NET BALANCE',
                _formatAmount(netBalance),
                netBalance >= 0 ? accent : expenseColor,
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          if (rows.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(24),
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: border),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Text(
                'No transactions recorded for this statement.',
                style: pw.TextStyle(fontSize: 10, color: muted),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Date', 'Category', 'Title', 'Payment', 'Type', 'Amount'],
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: slate),
              cellStyle: pw.TextStyle(fontSize: 8.5, color: slate),
              oddRowDecoration: pw.BoxDecoration(color: zebra),
              border: pw.TableBorder.all(color: border, width: 0.4),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.4),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(2.4),
                3: const pw.FlexColumnWidth(1.2),
                4: const pw.FlexColumnWidth(1.0),
                5: const pw.FlexColumnWidth(1.3),
              },
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerLeft,
                4: pw.Alignment.center,
                5: pw.Alignment.centerRight,
              },
              data: rows
                  .map(
                    (r) => [
                      r['date'] as String,
                      r['category'] as String,
                      r['title'] as String,
                      (r['paymentMethod'] as String?) ?? '-',
                      (r['type'] as String).toUpperCase(),
                      _formatAmount((r['amount'] as num).toDouble()),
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
    final walletName =
        (accountName != null && accountName.trim().isNotEmpty) ? accountName.trim() : 'All Wallets';
    final generatedAt = _formatGeneratedAt(DateTime.now());

    final bytes = await ExportOptimizer.runInBackground(
      'pdf_export',
      _buildPdfBytes,
      {
        'title': title,
        'walletName': walletName,
        'generatedAt': generatedAt,
        'rows': rows,
      },
    );

    return ExportServiceHelper.finalizeExport(
      bytes: bytes,
      expectedExtension: '.pdf',
      exportFormat: 'PDF',
      reportType: 'Statement',
      template: 'Clean Statement',
      title: title,
      ownerId: ownerId,
      pageCount: (rows.length / 28).ceil().clamp(1, 999),
      share: share,
      filtersApplied: {
        if (accountId != null && accountId.isNotEmpty) 'accountId': accountId,
        'accountName': walletName,
      },
      historyRepository: _historyRepository,
    );
  }
}
