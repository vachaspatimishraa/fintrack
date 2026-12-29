import 'dart:async';
import 'dart:convert';
import 'package:isar/isar.dart';
import 'package:fintrack/core/database/isar/collections/report_history_collection.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/features/reports/domain/entities/report_history_model.dart';
import 'package:fintrack/features/reports/domain/repositories/report_history_repository.dart';

class ReportHistoryRepositoryImpl implements ReportHistoryRepository {
  final Isar? _isar;
  final SyncService? _syncService;
  final List<ReportHistoryEntry> _memoryHistory = [];
  final StreamController<List<ReportHistoryEntry>> _memoryController =
      StreamController<List<ReportHistoryEntry>>.broadcast();

  ReportHistoryRepositoryImpl({Isar? isar, SyncService? syncService})
      : _isar = isar,
        _syncService = syncService;

  ReportHistoryEntry _toEntity(ReportHistoryCollection col) {
    Map<String, dynamic> filters = {};
    try {
      filters = Map<String, dynamic>.from(jsonDecode(col.filtersJson) as Map);
    } catch (_) {}
    return ReportHistoryEntry(
      id: col.uuid,
      reportName: col.reportName,
      reportType: col.reportType,
      exportFormat: col.exportFormat,
      filePath: col.filePath,
      fileSize: col.fileSize,
      pageCount: col.pageCount,
      createdAt: col.createdAt,
      updatedAt: col.updatedAt,
      status: col.status,
      template: col.template,
      filtersApplied: filters,
      ownerId: col.ownerId,
      syncStatus: col.syncStatus,
    );
  }

  ReportHistoryCollection _toCollection(ReportHistoryEntry entry) {
    return ReportHistoryCollection()
      ..uuid = entry.id
      ..reportName = entry.reportName
      ..reportType = entry.reportType
      ..exportFormat = entry.exportFormat
      ..filePath = entry.filePath
      ..fileSize = entry.fileSize
      ..pageCount = entry.pageCount
      ..createdAt = entry.createdAt
      ..updatedAt = entry.updatedAt
      ..status = entry.status
      ..template = entry.template
      ..filtersJson = jsonEncode(entry.filtersApplied)
      ..ownerId = entry.ownerId
      ..syncStatus = entry.syncStatus;
  }

  void _emitMemory() {
    if (!_memoryController.isClosed) {
      _memoryController.add(List.unmodifiable(_memoryHistory));
    }
  }

  @override
  Future<void> saveReportHistory(ReportHistoryEntry entry) async {
    final isar = _isar;
    if (isar != null) {
      final col = _toCollection(entry);
      await isar.writeTxn(() => isar.reportHistoryCollections.put(col));
      return;
    }
    _memoryHistory.removeWhere((e) => e.id == entry.id);
    _memoryHistory.add(entry);
    _emitMemory();
  }

  @override
  Future<List<ReportHistoryEntry>> getReportHistory() async {
    final isar = _isar;
    if (isar != null) {
      final cols = await isar.reportHistoryCollections.where().sortByCreatedAtDesc().findAll();
      return cols.map(_toEntity).toList();
    }
    return List.unmodifiable(_memoryHistory);
  }

  @override
  Stream<List<ReportHistoryEntry>> watchReportHistory() {
    final isar = _isar;
    if (isar != null) {
      return isar.reportHistoryCollections
          .where()
          .sortByCreatedAtDesc()
          .watch(fireImmediately: true)
          .map((cols) => cols.map(_toEntity).toList());
    }
    late final StreamController<List<ReportHistoryEntry>> controller;
    StreamSubscription<List<ReportHistoryEntry>>? sub;
    controller = StreamController<List<ReportHistoryEntry>>(
      onListen: () {
        controller.add(List.unmodifiable(_memoryHistory));
        sub = _memoryController.stream.listen(controller.add);
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> renameReport(String id, String newName) async {
    final isar = _isar;
    if (isar != null) {
      final existing = await isar.reportHistoryCollections.filter().uuidEqualTo(id).findFirst();
      if (existing != null) {
        existing.reportName = newName;
        existing.updatedAt = DateTime.now();
        await isar.writeTxn(() => isar.reportHistoryCollections.put(existing));
      }
      return;
    }
    final index = _memoryHistory.indexWhere((e) => e.id == id);
    if (index >= 0) {
      _memoryHistory[index] = _memoryHistory[index].copyWith(
        reportName: newName,
        updatedAt: DateTime.now(),
      );
      _emitMemory();
    }
  }

  @override
  Future<void> deleteReport(String id) async {
    final isar = _isar;
    if (isar != null) {
      await isar.writeTxn(() => isar.reportHistoryCollections.filter().uuidEqualTo(id).deleteAll());
      return;
    }
    _memoryHistory.removeWhere((e) => e.id == id);
    _emitMemory();
  }

  @override
  Future<void> deleteAllReports() async {
    final isar = _isar;
    if (isar != null) {
      await isar.writeTxn(() => isar.reportHistoryCollections.clear());
      return;
    }
    _memoryHistory.clear();
    _emitMemory();
  }

  @override
  Future<List<ReportHistoryEntry>> searchReports(String query) async {
    final history = await getReportHistory();
    if (query.isEmpty) return history;
    final term = query.toLowerCase();
    return history.where((e) {
      return e.reportName.toLowerCase().contains(term) ||
          e.reportType.toLowerCase().contains(term) ||
          e.exportFormat.toLowerCase().contains(term);
    }).toList();
  }

  @override
  Future<List<ReportHistoryEntry>> filterReports({
    String? format,
    String? type,
    String? status,
    DateTime? startDate,
  }) async {
    final history = await getReportHistory();
    return history.where((e) {
      if (format != null && e.exportFormat.toLowerCase() != format.toLowerCase()) return false;
      if (type != null && e.reportType.toLowerCase() != type.toLowerCase()) return false;
      if (status != null && e.status.toLowerCase() != status.toLowerCase()) return false;
      if (startDate != null && e.createdAt.isBefore(startDate)) return false;
      return true;
    }).toList();
  }

  @override
  Future<Map<String, dynamic>> calculateStorageUsage() async {
    final history = await getReportHistory();
    if (history.isEmpty) {
      return {
        'totalCount': 0,
        'totalSize': 0.0,
        'averageSize': 0.0,
      };
    }

    final totalSize = history.fold<int>(0, (sum, e) => sum + e.fileSize);
    final totalCount = history.length;

    return {
      'totalCount': totalCount,
      'totalSize': totalSize / (1024 * 1024),
      'averageSize': (totalSize / totalCount) / 1024,
    };
  }

  @override
  Future<void> syncHistory() async {
    final history = await getReportHistory();
    for (final entry in history.where((e) => e.syncStatus == 'local')) {
      final synced = entry.copyWith(syncStatus: 'synced', updatedAt: DateTime.now());
      await saveReportHistory(synced);
      await _syncService?.queueSync(
        entityType: 'report_history',
        entityUuid: entry.id,
        action: 'update',
        payload: {
          'id': synced.id,
          'report_name': synced.reportName,
          'report_type': synced.reportType,
          'export_format': synced.exportFormat,
          'file_size': synced.fileSize,
          'created_at': synced.createdAt.toIso8601String(),
          'updated_at': synced.updatedAt.toIso8601String(),
        },
      );
    }
  }
}
