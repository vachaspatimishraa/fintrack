import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/core/utils/formatter.dart';

/// Clean, logo-free, shareable PDF export service.
class PdfService {
  Future<void> exportTransactions(
    List<TransactionEntity> transactions,
    String title, {
    String walletName = 'All Wallets',
  }) async {
    final pdf = pw.Document(title: title, author: 'FinTrack');
    final generatedAt = AppFormatter.formatFriendlyDateTime(DateTime.now());

    final accent = PdfColor.fromInt(0xFF098253);
    final slate = PdfColor.fromInt(0xFF0F172A);
    final muted = PdfColor.fromInt(0xFF475569);
    final border = PdfColor.fromInt(0xFFE2E8F0);
    final zebra = PdfColor.fromInt(0xFFF8FAFC);
    final incomeColor = PdfColor.fromInt(0xFF15803D);
    final expenseColor = PdfColor.fromInt(0xFFB91C1C);

    double totalIncome = 0;
    double totalExpense = 0;
    for (final tx in transactions) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }
    final netBalance = totalIncome - totalExpense;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (_) => pw.Container(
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
                'FinTrack  |  $walletName  |  ${transactions.length} transactions',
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
              _summaryBox('TOTAL INCOME', totalIncome, incomeColor, zebra, border, muted),
              pw.SizedBox(width: 8),
              _summaryBox('TOTAL EXPENSE', totalExpense, expenseColor, zebra, border, muted),
              pw.SizedBox(width: 8),
              _summaryBox('NET BALANCE', netBalance, netBalance >= 0 ? accent : expenseColor, zebra, border, muted),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Category', 'Title', 'Payment', 'Type', 'Amount'],
            headerStyle: pw.TextStyle(color: PdfColors.white, fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            headerDecoration: pw.BoxDecoration(color: slate),
            cellStyle: pw.TextStyle(fontSize: 8.5, color: slate),
            oddRowDecoration: pw.BoxDecoration(color: zebra),
            border: pw.TableBorder.all(color: border, width: 0.4),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            cellAlignments: {
              4: pw.Alignment.center,
              5: pw.Alignment.centerRight,
            },
            data: transactions
                .map(
                  (tx) => [
                    AppFormatter.formatDate(tx.date),
                    tx.category,
                    tx.title.isNotEmpty ? tx.title : tx.description,
                    tx.paymentMethod,
                    tx.type.toUpperCase(),
                    tx.amount.toStringAsFixed(2),
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/fintrack_report_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(await pdf.save());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'FinTrack Statement — $walletName ($generatedAt)',
      ),
    );
  }

  static pw.Widget _summaryBox(
    String label,
    double amount,
    PdfColor valueColor,
    PdfColor bg,
    PdfColor border,
    PdfColor muted,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          border: pw.Border.all(color: border, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: 8.5, color: muted, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(
              amount.toStringAsFixed(2),
              style: pw.TextStyle(fontSize: 13, color: valueColor, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
