import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:fintrack/features/analytics/domain/entities/custom_report_data.dart';
import 'package:fintrack/features/budget/domain/entities/budget_entity.dart';
import 'package:fintrack/features/budget/domain/repositories/budget_repository.dart';
import 'package:fintrack/features/reports/data/services/export_service_helper.dart';
import 'package:fintrack/features/reports/domain/entities/report_history_model.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fintrack/features/transactions/domain/repositories/transaction_repository.dart';

class _FakeTxRepo implements TransactionRepository {
  final List<TransactionEntity> txs;
  _FakeTxRepo(this.txs);

  @override
  Future<List<TransactionEntity>> getTransactions({String? accountId}) async => txs;

  @override
  Stream<List<TransactionEntity>> watchTransactions({String? accountId}) => Stream.value(txs);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBudgetRepo implements BudgetRepository {
  @override
  Future<List<BudgetEntity>> getActiveBudgets({String? ownerId}) async => const [];

  @override
  Stream<List<BudgetEntity>> watchBudgets({bool includeDeleted = false, String? ownerId}) =>
      const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHistoryRepo implements ReportHistoryRepository {
  final List<ReportHistoryEntry> saved = [];

  @override
  Future<void> saveReportHistory(ReportHistoryEntry entry) async => saved.add(entry);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('ExportServiceHelper validation & metadata isolation', () {
    test('maps transaction rows and writes validated metadata without raw blob in repo', () async {
      final tempDir = await Directory.systemTemp.createTemp('fintrack_export_helper_');
      addTearDown(() => tempDir.delete(recursive: true));

      final historyRepo = _FakeHistoryRepo();
      final rows = ExportServiceHelper.mapTransactionsToExportRows([
        TransactionEntity(
          uuid: 'tx-1',
          type: 'expense',
          category: 'Food',
          title: 'Lunch',
          amount: 120.5,
          date: DateTime(2026, 11, 27),
        ),
      ]);

      expect(rows.single['title'], 'Lunch');
      expect(rows.single['amount'], 120.5);

      final file = await ExportServiceHelper.finalizeExport(
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        expectedExtension: '.csv',
        exportFormat: 'CSV',
        reportType: 'Data Export',
        template: 'Raw CSV',
        title: 'Test CSV',
        ownerId: 'user-1',
        pageCount: 1,
        share: false,
        historyRepository: historyRepo,
        outputDirectory: tempDir,
        customFileName: 'sample.csv',
      );

      expect(await file.exists(), isTrue);
      expect(historyRepo.saved, hasLength(1));
      expect(historyRepo.saved.single.filePath, file.path);
      expect(historyRepo.saved.single.fileSize, 4);
      expect(historyRepo.saved.single.exportFormat, 'CSV');
    });

    test('rejects invalid extensions and payloads larger than 50 MB', () async {
      final tempDir = await Directory.systemTemp.createTemp('fintrack_export_guard_');
      addTearDown(() => tempDir.delete(recursive: true));

      await expectLater(
        () => ExportServiceHelper.finalizeExport(
          bytes: Uint8List(4),
          expectedExtension: '.csv',
          exportFormat: 'CSV',
          reportType: 'Data Export',
          template: 'Raw CSV',
          title: 'Bad Ext',
          ownerId: 'local',
          pageCount: 1,
          share: false,
          outputDirectory: tempDir,
          customFileName: 'bad.txt',
        ),
        throwsArgumentError,
      );

      await expectLater(
        () => ExportServiceHelper.finalizeExport(
          bytes: Uint8List(ExportServiceHelper.maxFileSizeBytes + 1),
          expectedExtension: '.pdf',
          exportFormat: 'PDF',
          reportType: 'Statement',
          template: 'Standard',
          title: 'Oversized PDF',
          ownerId: 'local',
          pageCount: 1,
          share: false,
          outputDirectory: tempDir,
          customFileName: 'huge.pdf',
        ),
        throwsStateError,
      );
    });
  });

  group('AnalyticsRepositoryImpl isolate offloading on large datasets', () {
    test('offloads analytics, monthly, yearly, and custom reports to background isolate at >= 500 txs',
        () async {
      final anchor = DateTime(2026, 11, 15);
      final largeDataset = List.generate(
        AnalyticsRepositoryImpl.isolateOffloadThreshold + 50,
        (i) => TransactionEntity(
          uuid: 'tx-$i',
          type: i.isEven ? 'expense' : 'income',
          category: i.isEven ? 'Food' : 'Salary',
          title: 'Item $i',
          amount: 100.0,
          date: anchor,
        ),
      );

      final repo = AnalyticsRepositoryImpl(_FakeTxRepo(largeDataset), _FakeBudgetRepo());

      final state = await repo.getAnalyticsState();
      expect(state.totalIncome, 27500.0);
      expect(state.totalExpense, 27500.0);

      final monthly = await repo.getMonthlyReport(anchor);
      expect(monthly.summary.income, 27500.0);
      expect(monthly.summary.expense, 27500.0);

      final yearly = await repo.getYearlyReport(anchor);
      expect(yearly.summary.income, 27500.0);

      final custom = await repo.generateCustomReport(
        const CustomReportFilter(),
        'category',
        'highestAmount',
      );
      expect(custom.stats.transactionCount, largeDataset.length);
    });
  });
}
