import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:fintrack/features/reports/data/services/export_service_helper.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/reports/domain/utils/export_optimizer.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

/// Generates CSV transaction exports on a background isolate and logs history metadata.
class CsvExportService {
  static const int maxFileSizeBytes = ExportServiceHelper.maxFileSizeBytes;

  final ReportHistoryRepository? _historyRepository;

  CsvExportService([this._historyRepository]);

  static String _escapeCsv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static String _buildCsv(List<Map<String, dynamic>> rows) {
    final buffer = StringBuffer()..writeln('Date,Category,Title,Type,Amount');
    for (final r in rows) {
      buffer.writeln(
        [
          _escapeCsv(r['date'] as String),
          _escapeCsv(r['category'] as String),
          _escapeCsv(r['title'] as String),
          _escapeCsv((r['type'] as String).toUpperCase()),
          (r['amount'] as num).toStringAsFixed(2),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  Future<File> exportTransactions(
    List<TransactionEntity> transactions, {
    String title = 'FinTrack CSV Export',
    String ownerId = 'local',
    String? accountId,
    String? accountName,
    bool share = false,
  }) async {
    final rows = ExportServiceHelper.mapTransactionsToExportRows(transactions);
    final csvContent = await ExportOptimizer.runInBackground(
      'csv_export',
      _buildCsv,
      rows,
    );

    return ExportServiceHelper.finalizeExport(
      bytes: Uint8List.fromList(utf8.encode(csvContent)),
      expectedExtension: '.csv',
      exportFormat: 'CSV',
      reportType: 'Data Export',
      template: 'Raw CSV',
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
