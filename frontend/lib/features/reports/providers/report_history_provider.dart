import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/accounts/providers/account_provider.dart';
import 'package:fintrack/features/reports/domain/entities/report_history_model.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';
import 'package:fintrack/features/reports/data/repositories/report_history_repository_impl.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';

final reportHistoryRepositoryProvider = Provider<ReportHistoryRepository>((ref) {
  final isarService = ref.watch(isarInitializationServiceProvider);
  final syncService = ref.watch(syncServiceProvider);
  return ReportHistoryRepositoryImpl(
    isar: isarService.isar,
    syncService: syncService,
  );
});

final reportHistoryStreamProvider = StreamProvider<List<ReportHistoryEntry>>((ref) {
  final repository = ref.watch(reportHistoryRepositoryProvider);
  return repository.watchReportHistory();
});

final reportHistorySearchQueryProvider = StateProvider<String>((ref) => '');
final reportHistoryFormatFilterProvider = StateProvider<String?>((ref) => null);
final reportHistoryTypeFilterProvider = StateProvider<String?>((ref) => null);

final reportHistoryListProvider = Provider<List<ReportHistoryEntry>>((ref) {
  final historyAsync = ref.watch(reportHistoryStreamProvider);
  final selectedAccountId = ref.watch(currentAccountProvider);
  final searchQuery = ref.watch(reportHistorySearchQueryProvider).toLowerCase();
  final formatFilter = ref.watch(reportHistoryFormatFilterProvider);
  final typeFilter = ref.watch(reportHistoryTypeFilterProvider);

  return historyAsync.maybeWhen(
    data: (list) {
      return list.where((e) {
        if (selectedAccountId != null && selectedAccountId.isNotEmpty) {
          final entryAccountId = e.filtersApplied['accountId']?.toString();
          if (entryAccountId != selectedAccountId) {
            return false;
          }
        }
        // Search
        if (searchQuery.isNotEmpty &&
            !e.reportName.toLowerCase().contains(searchQuery) &&
            !e.reportType.toLowerCase().contains(searchQuery)) {
          return false;
        }
        // Format filter
        if (formatFilter != null && e.exportFormat.toLowerCase() != formatFilter.toLowerCase()) {
          return false;
        }
        // Type filter
        if (typeFilter != null && e.reportType.toLowerCase() != typeFilter.toLowerCase()) {
          return false;
        }
        return true;
      }).toList();
    },
    orElse: () => [],
  );
});

final storageUsageProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final selectedAccountId = ref.watch(currentAccountProvider);
  if (selectedAccountId != null && selectedAccountId.isNotEmpty) {
    final scopedList = ref.watch(reportHistoryListProvider);
    final totalBytes = scopedList.fold<int>(0, (sum, e) => sum + e.fileSize);
    return {
      'totalBytes': totalBytes,
      'fileCount': scopedList.length,
    };
  }
  final repository = ref.watch(reportHistoryRepositoryProvider);
  // Re-run whenever history changes
  ref.watch(reportHistoryStreamProvider);
  return repository.calculateStorageUsage();
});
