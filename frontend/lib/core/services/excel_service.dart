import 'dart:io';
import 'package:excel/excel.dart' as xl;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/core/utils/formatter.dart';

/// Clean, logo-free Excel (.xlsx) export service with app name, wallet name, and generation date.
class ExcelService {
  Future<void> exportTransactions(
    List<TransactionEntity> transactions, {
    String walletName = 'All Wallets',
    String reportTitle = 'Transaction Statement',
  }) async {
    final generatedAt = AppFormatter.formatFriendlyDateTime(DateTime.now());
    final excel = xl.Excel.createExcel();
    final sheetName = 'Transactions';
    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];

    sheet.appendRow([xl.TextCellValue('App'), xl.TextCellValue('FinTrack')]);
    sheet.appendRow([xl.TextCellValue('Report'), xl.TextCellValue(reportTitle)]);
    sheet.appendRow([xl.TextCellValue('Wallet'), xl.TextCellValue(walletName)]);
    sheet.appendRow([xl.TextCellValue('Generated'), xl.TextCellValue(generatedAt)]);
    sheet.appendRow([xl.TextCellValue('')]);

    sheet.appendRow([
      xl.TextCellValue('Date'),
      xl.TextCellValue('Category'),
      xl.TextCellValue('Title'),
      xl.TextCellValue('Payment Method'),
      xl.TextCellValue('Type'),
      xl.TextCellValue('Amount'),
      xl.TextCellValue('Notes'),
    ]);

    double totalIncome = 0;
    double totalExpense = 0;
    for (final tx in transactions) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
      sheet.appendRow([
        xl.TextCellValue(AppFormatter.formatDate(tx.date)),
        xl.TextCellValue(tx.category),
        xl.TextCellValue(tx.title),
        xl.TextCellValue(tx.paymentMethod),
        xl.TextCellValue(tx.type.toUpperCase()),
        xl.DoubleCellValue(tx.amount),
        xl.TextCellValue(tx.description),
      ]);
    }

    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow([xl.TextCellValue('Total Income'), xl.DoubleCellValue(totalIncome)]);
    sheet.appendRow([xl.TextCellValue('Total Expense'), xl.DoubleCellValue(totalExpense)]);
    sheet.appendRow([xl.TextCellValue('Net Balance'), xl.DoubleCellValue(totalIncome - totalExpense)]);

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/fintrack_report_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'FinTrack Excel Statement — $walletName ($generatedAt)',
        ),
      );
    }
  }
}
