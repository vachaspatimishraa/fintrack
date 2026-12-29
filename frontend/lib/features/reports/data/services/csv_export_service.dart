import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:fintrack/features/reports/data/services/export_service_helper.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/reports/domain/utils/export_optimizer.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

/// Generates clean, shareable CSV exports with metadata headers and formula-injection escaping.
class CsvExportService {
  static const int maxFileSizeBytes = ExportServiceHelper.maxFileSizeBytes;

  final ReportHistoryRepository? _historyRepository;

  CsvExportService([this._historyRepository]);

  static String _formatGeneratedAt(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  static String _escapeCsv(String value) {
    var safe = value;
    if (safe.isNotEmpty && RegExp(r'^[=+\-@\t\r]').hasMatch(safe)) {
      safe = "'$safe";
    }
    return '"${safe.replaceAll('"', '""')}"';
  }

  static String _buildCsv(Map<String, dynamic> input) {
    final title = input['title'] as String;
    final walletName = input['walletName'] as String;
    final generatedAt = input['generatedAt'] as String;
    final rows = (input['rows'] as List).cast<Map<String, dynamic>>();

    final buffer = StringBuffer()
      ..writeln('# App: FinTrack')
      ..writeln('# Report: $title')
      ..writeln('# Wallet: $walletName')
      ..writeln('# Generated: $generatedAt')
      ..writeln('Date,Category,Title,Payment Method,Type,Amount,Notes');

    for (final r in rows) {
      buffer.writeln(
        [
          _escapeCsv(r['date'] as String),
          _escapeCsv(r['category'] as String),
          _escapeCsv(r['title'] as String),
          _escapeCsv((r['paymentMethod'] as String?) ?? ''),
          _escapeCsv((r['type'] as String).toUpperCase()),
          (r['amount'] as num).toStringAsFixed(2),
          _escapeCsv((r['description'] as String?) ?? ''),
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
    final walletName =
        (accountName != null && accountName.trim().isNotEmpty) ? accountName.trim() : 'All Wallets';
    final generatedAt = _formatGeneratedAt(DateTime.now());

    final csvContent = await ExportOptimizer.runInBackground(
      'csv_export',
      _buildCsv,
      {
        'title': title,
        'walletName': walletName,
        'generatedAt': generatedAt,
        'rows': rows,
      },
    );

    return ExportServiceHelper.finalizeExport(
      bytes: Uint8List.fromList(utf8.encode(csvContent)),
      expectedExtension: '.csv',
      exportFormat: 'CSV',
      reportType: 'Data Export',
      template: 'Clean CSV',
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
