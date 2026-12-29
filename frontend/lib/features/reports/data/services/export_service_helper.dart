import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/features/reports/domain/entities/report_history_model.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';

/// Shared validation, row-mapping, metadata persistence, and file output helper
/// for report exporters (`PDFExportService`, `ExcelExportService`, `CsvExportService`).
class ExportServiceHelper {
  static const int maxFileSizeBytes = 50 * 1024 * 1024;
  static const _uuid = Uuid();

  const ExportServiceHelper._();

  /// Converts domain transactions into isolate-friendly primitive row maps.
  static List<Map<String, dynamic>> mapTransactionsToExportRows(
    List<TransactionEntity> transactions,
  ) {
    return transactions
        .map(
          (tx) => {
            'date': tx.date.toIso8601String().split('T').first,
            'category': tx.category,
            'title': tx.title.isNotEmpty ? tx.title : tx.description,
            'paymentMethod': tx.paymentMethod,
            'type': tx.type,
            'amount': tx.amount,
            'description': tx.description,
          },
        )
        .toList(growable: false);
  }

  /// Validates export size/extension, writes [bytes] to a temp file, records
  /// metadata in [historyRepository], and optionally invokes system share.
  static Future<File> finalizeExport({
    required Uint8List bytes,
    required String expectedExtension,
    required String exportFormat,
    required String reportType,
    required String template,
    required String title,
    required String ownerId,
    required int pageCount,
    required bool share,
    Map<String, dynamic> filtersApplied = const {},
    ReportHistoryRepository? historyRepository,
    Directory? outputDirectory,
    String? customFileName,
  }) async {
    final normalizedExt = expectedExtension.startsWith('.')
        ? expectedExtension.toLowerCase()
        : '.${expectedExtension.toLowerCase()}';

    if (bytes.length > maxFileSizeBytes) {
      throw StateError(
        'Generated $exportFormat exceeds 50 MB export limit.',
      );
    }

    final fileName =
        customFileName ?? 'fintrack_report_${DateTime.now().millisecondsSinceEpoch}$normalizedExt';
    if (!fileName.toLowerCase().endsWith(normalizedExt)) {
      throw ArgumentError('Invalid $exportFormat file extension.');
    }

    final dir = outputDirectory ?? await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes);

    final now = DateTime.now();
    await historyRepository?.saveReportHistory(
      ReportHistoryEntry(
        id: _uuid.v4(),
        reportName: title,
        reportType: reportType,
        exportFormat: exportFormat,
        filePath: file.path,
        fileSize: bytes.length,
        pageCount: pageCount,
        createdAt: now,
        updatedAt: now,
        status: 'Available',
        template: template,
        filtersApplied: filtersApplied,
        ownerId: ownerId,
        syncStatus: 'local',
      ),
    );

    if (share) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: title),
      );
    }

    return file;
  }
}
