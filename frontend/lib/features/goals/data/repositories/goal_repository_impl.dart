import 'dart:async';
import 'dart:convert';
import 'package:isar/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/features/goals/data/mappers/goal_mapper.dart';
import 'package:fintrack/features/goals/domain/entities/contribution_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_analytics_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_forecast_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_progress_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_reminder_model.dart';
import 'package:fintrack/features/goals/domain/entities/goal_sync_status.dart';
import 'package:fintrack/features/goals/domain/entities/goal_template_model.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/domain/repositories/goal_repository.dart';
import 'package:fintrack/features/goals/data/datasources/local/goals_local_datasource.dart';
import 'package:fintrack/features/goals/domain/repositories/goals_remote_datasource.dart';
import 'package:fintrack/features/goals/domain/services/goal_analytics_service.dart';
import 'package:fintrack/features/goals/domain/services/goal_engine.dart';
import 'package:fintrack/features/goals/domain/services/goal_notification_service.dart';
import 'package:fintrack/features/goals/domain/utils/goals_performance_service.dart';

class GoalRepositoryImpl implements GoalRepository {
  final GoalsLocalDatasource _localDatasource;
  final GoalsRemoteDatasource _remoteDatasource;
  final FinTrackApiClient? _apiClient;
  final SyncService? _syncService;
  final Isar? _isar;
  final SharedPreferences? _prefs;
  final GoalNotificationService? _notificationService;

  static const String _remindersKey = 'goal_reminders_json';
  static const String _templatesKey = 'goal_custom_templates_json';
  static const _uuid = Uuid();

  final Map<String, GoalEntity> _goalCache = {};
  List<GoalEntity>? _cachedGoalList;
  DateTime? _lastFetchTime;

  final List<GoalReminderModel> _memoryReminders = [];
  final List<GoalTemplateModel> _memoryCustomTemplates = [];
  bool _syncPaused = false;
  GoalSyncStatus _syncStatus = const GoalSyncStatus(isSyncing: false, pendingItems: 0);
  final StreamController<GoalSyncStatus> _syncStatusController =
      StreamController<GoalSyncStatus>.broadcast();

  static const List<GoalTemplateModel> _builtInTemplates = [
    GoalTemplateModel(
      uuid: 'tpl-emergency-fund',
      title: 'Emergency Fund',
      category: 'Safety Net',
      suggestedAmount: 100000,
      description: '6 months of essential living expenses.',
      commonMilestones: ['1 Month Buffer', '3 Months Buffer', '6 Months Target'],
    ),
    GoalTemplateModel(
      uuid: 'tpl-vacation',
      title: 'Dream Vacation',
      category: 'Travel',
      suggestedAmount: 50000,
      description: 'Flights, accommodation, and travel experiences.',
      commonMilestones: ['Flights Booked', 'Hotel Reserved', 'Spending Money Ready'],
    ),
    GoalTemplateModel(
      uuid: 'tpl-education',
      title: 'Education & Skills',
      category: 'Education',
      suggestedAmount: 40000,
      description: 'Courses, certifications, or tuition savings.',
      commonMilestones: ['Registration Fee', 'Halfway Saved', 'Full Tuition'],
    ),
    GoalTemplateModel(
      uuid: 'tpl-home-downpayment',
      title: 'Home Down Payment',
      category: 'Housing',
      suggestedAmount: 500000,
      description: 'Initial deposit and closing costs for a new home.',
      commonMilestones: ['25% Saved', '50% Saved', '75% Saved', 'Ready to Close'],
    ),
  ];

  GoalRepositoryImpl({
    required GoalsLocalDatasource localDatasource,
    required GoalsRemoteDatasource remoteDatasource,
    FinTrackApiClient? apiClient,
    SyncService? syncService,
    Isar? isar,
    SharedPreferences? prefs,
    GoalNotificationService? notificationService,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _apiClient = apiClient,
        _syncService = syncService,
        _isar = isar,
        _prefs = prefs,
        _notificationService = notificationService;

  String get _currentUserId => _apiClient?.currentUser?.id ?? '';

  void _invalidateCache() {
    _goalCache.clear();
    _cachedGoalList = null;
    _lastFetchTime = null;
  }

  void _emitSyncStatus(GoalSyncStatus status) {
    _syncStatus = status;
    if (!_syncStatusController.isClosed) {
      _syncStatusController.add(status);
    }
  }

  @override
  Future<List<GoalEntity>> loadGoals() => getGoals();

  Future<List<GoalEntity>> getGoals({bool includeDeleted = false}) async {
    if (!includeDeleted && _cachedGoalList != null && _lastFetchTime != null) {
      if (DateTime.now().difference(_lastFetchTime!).inMinutes < 5) {
        return _cachedGoalList!;
      }
    }

    return GoalsPerformanceService.track('getGoals', () async {
      final models = await _localDatasource.loadGoals(_currentUserId);
      final entities = models
          .where((m) => includeDeleted || !m.isDeleted)
          .map(GoalMapper.toEntity)
          .toList();

      if (!includeDeleted) {
        _cachedGoalList = entities;
        _lastFetchTime = DateTime.now();
      }
      for (final e in entities) {
        _goalCache[e.uuid] = e;
      }

      return entities;
    });
  }

  @override
  Stream<List<GoalEntity>> watchGoals() {
    return _localDatasource.watchGoals(_currentUserId).map(
          (models) => models
              .where((m) => !m.isDeleted)
              .map(GoalMapper.toEntity)
              .toList(),
        );
  }

  @override
  Future<GoalEntity?> loadGoal(String goalId) async {
    if (_goalCache.containsKey(goalId)) return _goalCache[goalId];

    return GoalsPerformanceService.track('getGoalByUuid', () async {
      final model = await _localDatasource.findGoalByUuid(goalId);
      if (model != null && !model.isDeleted) {
        final entity = GoalMapper.toEntity(model);
        _goalCache[goalId] = entity;
        return entity;
      }
      return null;
    });
  }

  Future<GoalEntity?> getGoalByUuid(String uuid) => loadGoal(uuid);

  Future<void> createGoal(GoalEntity goal) => saveGoal(goal);

  @override
  Future<void> saveGoal(GoalEntity goal) async {
    await GoalsPerformanceService.track('saveGoal', () async {
      final isNew = goal.uuid.isEmpty;
      final now = DateTime.now();
      final normalizedStatus = goal.currentAmount >= goal.targetAmount && goal.targetAmount > 0 && goal.status == 'active'
          ? 'completed'
          : goal.status;
      final normalized = goal.copyWith(
        uuid: isNew ? _uuid.v4() : goal.uuid,
        ownerId: goal.ownerId.isEmpty ? _currentUserId : goal.ownerId,
        status: normalizedStatus,
        createdAt: isNew ? now : goal.createdAt,
        updatedAt: now,
        syncStatus: 'pending',
        version: isNew ? 1 : goal.version + 1,
      );
      final model = GoalMapper.toModel(normalized);
      await _localDatasource.saveGoal(model);
      _invalidateCache();
      _goalCache[normalized.uuid] = normalized;

      await _recordHistory(
        goalId: normalized.uuid,
        action: isNew ? 'created' : 'updated',
        newValue: normalized.status,
      );

      if (!_syncPaused && _syncService != null) {
        await _syncService.queueSync(
          entityType: 'goal',
          entityUuid: normalized.uuid,
          action: isNew ? 'create' : 'update',
          payload: model.toJson(),
        );
      }
    });
  }

  Future<void> updateGoal(GoalEntity goal) => saveGoal(goal);

  @override
  Future<void> archiveGoal(String goalId) async {
    final goal = await loadGoal(goalId);
    if (goal != null) {
      await saveGoal(goal.copyWith(status: 'archived', updatedAt: DateTime.now()));
    }
  }

  @override
  Future<void> restoreGoal(String goalId) async {
    final model = await _localDatasource.findGoalByUuid(goalId);
    if (model != null) {
      final restored = GoalMapper.toEntity(model).copyWith(
        isDeleted: false,
        status: model.status == 'archived' ? 'active' : model.status,
        updatedAt: DateTime.now(),
        syncStatus: 'pending',
      );
      await saveGoal(restored);
    }
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    await GoalsPerformanceService.track('deleteGoal', () async {
      await _localDatasource.deleteGoal(goalId);
      _invalidateCache();
      if (!_syncPaused && _syncService != null) {
        await _syncService.queueSync(
          entityType: 'goal',
          entityUuid: goalId,
          action: 'delete',
          payload: {},
        );
      }
    });
  }

  // Milestone APIs
  @override
  Future<List<MilestoneEntity>> loadMilestones(String goalId) async {
    final models = await _localDatasource.loadMilestones(goalId);
    final entities = models
        .map(
          (m) => MilestoneEntity(
            uuid: m.uuid,
            goalId: m.goalId,
            title: m.title,
            targetAmount: m.targetAmount,
            isCompleted: m.isCompleted,
            completedAt: m.completedAt,
            createdAt: m.createdAt,
            updatedAt: m.updatedAt,
          ),
        )
        .toList();
    entities.sort((a, b) => a.targetAmount.compareTo(b.targetAmount));
    return entities;
  }

  @override
  Future<void> addMilestone(MilestoneEntity milestone) async {
    final now = DateTime.now();
    final model = MilestoneModel()
      ..uuid = milestone.uuid.isEmpty ? _uuid.v4() : milestone.uuid
      ..goalId = milestone.goalId
      ..title = milestone.title
      ..targetAmount = milestone.targetAmount
      ..isCompleted = milestone.isCompleted
      ..completedAt = milestone.completedAt
      ..createdAt = now
      ..updatedAt = now;
    await _localDatasource.saveMilestone(model);
  }

  @override
  Future<void> updateMilestone(MilestoneEntity milestone) async {
    final model = MilestoneModel()
      ..uuid = milestone.uuid
      ..goalId = milestone.goalId
      ..title = milestone.title
      ..targetAmount = milestone.targetAmount
      ..isCompleted = milestone.isCompleted
      ..completedAt = milestone.isCompleted ? (milestone.completedAt ?? DateTime.now()) : null
      ..createdAt = milestone.createdAt
      ..updatedAt = DateTime.now();
    await _localDatasource.saveMilestone(model);
  }

  @override
  Future<void> deleteMilestone(String milestoneId) async {
    await _localDatasource.deleteMilestone(milestoneId);
  }

  // Contribution APIs
  @override
  Future<void> addContribution(ContributionEntity contribution) async {
    final uuid = contribution.uuid.isEmpty ? _uuid.v4() : contribution.uuid;
    final model = ContributionModel()
      ..uuid = uuid
      ..goalId = contribution.goalId
      ..amount = contribution.amount
      ..note = contribution.note
      ..transactionId = contribution.transactionId
      ..createdAt = contribution.createdAt;
    await _localDatasource.saveContribution(model);

    final goal = await loadGoal(contribution.goalId);
    if (goal != null) {
      final wasCompleted = goal.status == 'completed' ||
          (goal.currentAmount >= goal.targetAmount && goal.targetAmount > 0);
      final newAmount = (goal.currentAmount + contribution.amount).clamp(0.0, double.infinity);
      final reachedTarget = newAmount >= goal.targetAmount && goal.targetAmount > 0;
      final updatedGoal = goal.copyWith(
        currentAmount: newAmount,
        status: reachedTarget ? 'completed' : goal.status,
        updatedAt: DateTime.now(),
      );
      await saveGoal(updatedGoal);

      // Automatically mark any milestones whose threshold is now reached via GoalEngine
      final milestones = await loadMilestones(goal.uuid);
      final newlyCompleted = DeterministicGoalEngine.findNewlyCompletedMilestones(
        milestones: milestones,
        currentAmount: newAmount,
        evaluatedAt: DateTime.now(),
      );
      for (final completed in newlyCompleted) {
        await updateMilestone(completed);
        await _notificationService?.notifyMilestoneReached(
          goal: updatedGoal,
          milestone: completed,
        );
      }

      if (!wasCompleted && reachedTarget) {
        await _notificationService?.notifyGoalCompleted(goal: updatedGoal);
      }

      await _recordHistory(
        goalId: goal.uuid,
        action: 'contribution',
        oldValue: goal.currentAmount.toStringAsFixed(2),
        newValue: newAmount.toStringAsFixed(2),
      );
    }
  }

  @override
  Future<List<ContributionEntity>> loadContributions(String goalId) async {
    final models = await _localDatasource.loadContributions(goalId);
    final list = models
        .map(
          (c) => ContributionEntity(
            uuid: c.uuid,
            goalId: c.goalId,
            amount: c.amount,
            note: c.note,
            transactionId: c.transactionId,
            createdAt: c.createdAt,
          ),
        )
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> updateContribution(ContributionEntity contribution) async {
    final existing = await loadContributions(contribution.goalId);
    final previous = existing.where((c) => c.uuid == contribution.uuid).firstOrNull;
    final model = ContributionModel()
      ..uuid = contribution.uuid
      ..goalId = contribution.goalId
      ..amount = contribution.amount
      ..note = contribution.note
      ..transactionId = contribution.transactionId
      ..createdAt = contribution.createdAt;
    await _localDatasource.saveContribution(model);

    if (previous != null && previous.amount != contribution.amount) {
      final goal = await loadGoal(contribution.goalId);
      if (goal != null) {
        final delta = contribution.amount - previous.amount;
        final updatedAmount = (goal.currentAmount + delta).clamp(0.0, double.infinity);
        await saveGoal(goal.copyWith(currentAmount: updatedAmount));
      }
    }
  }

  @override
  Future<void> deleteContribution(String contributionId) async {
    if (_isar != null) {
      final existing = await _isar.contributionModels.filter().uuidEqualTo(contributionId).findFirst();
      if (existing != null) {
        final goal = await loadGoal(existing.goalId);
        await _localDatasource.deleteContribution(contributionId);
        if (goal != null) {
          final updatedAmount = (goal.currentAmount - existing.amount).clamp(0.0, double.infinity);
          await saveGoal(
            goal.copyWith(
              currentAmount: updatedAmount,
              status: updatedAmount < goal.targetAmount && goal.status == 'completed'
                  ? 'active'
                  : goal.status,
            ),
          );
        }
        return;
      }
    }
    await _localDatasource.deleteContribution(contributionId);
  }

  // Progress & Forecast APIs
  @override
  Future<GoalProgressModel> calculateProgress(String goalId) async {
    return DeterministicGoalEngine(this).calculateProgress(goalId);
  }

  @override
  Future<GoalForecastModel> forecastCompletion(String goalId) async {
    return DeterministicGoalEngine(this).forecast(goalId);
  }

  // Notification / Reminder APIs
  Future<List<GoalReminderModel>> _readReminders() async {
    final raw = _prefs?.getString(_remindersKey);
    if (raw == null || raw.isEmpty) return List.of(_memoryReminders);
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((item) {
        final map = item as Map<String, dynamic>;
        return GoalReminderModel(
          uuid: map['uuid'] as String,
          goalId: map['goalId'] as String,
          title: map['title'] as String,
          message: map['message'] as String,
          scheduledDate: DateTime.parse(map['scheduledDate'] as String),
          repeatInterval: map['repeatInterval'] as String? ?? 'None',
          isEnabled: map['isEnabled'] as bool? ?? true,
        );
      }).toList();
    } catch (_) {
      return List.of(_memoryReminders);
    }
  }

  Future<void> _writeReminders(List<GoalReminderModel> reminders) async {
    _memoryReminders
      ..clear()
      ..addAll(reminders);
    if (_prefs != null) {
      final payload = reminders
          .map(
            (r) => {
              'uuid': r.uuid,
              'goalId': r.goalId,
              'title': r.title,
              'message': r.message,
              'scheduledDate': r.scheduledDate.toIso8601String(),
              'repeatInterval': r.repeatInterval,
              'isEnabled': r.isEnabled,
            },
          )
          .toList();
      await _prefs.setString(_remindersKey, jsonEncode(payload));
    }
  }

  @override
  Future<void> scheduleGoalReminder(GoalReminderModel reminder) async {
    final list = await _readReminders();
    final item = reminder.uuid.isEmpty ? reminder.copyWith(uuid: _uuid.v4()) : reminder;
    list.removeWhere((r) => r.uuid == item.uuid);
    list.add(item);
    await _writeReminders(list);
    if (item.isEnabled) {
      await _notificationService?.scheduleReminder(item);
    } else {
      await _notificationService?.cancelReminder(item.uuid);
    }
  }

  @override
  Future<void> cancelReminder(String reminderId) async {
    final list = await _readReminders();
    list.removeWhere((r) => r.uuid == reminderId);
    await _writeReminders(list);
    await _notificationService?.cancelReminder(reminderId);
  }

  @override
  Future<void> updateReminder(GoalReminderModel reminder) async {
    await scheduleGoalReminder(reminder);
  }

  @override
  Future<List<GoalReminderModel>> loadReminders() => _readReminders();

  // Analytics APIs
  @override
  Future<GoalAnalyticsModel> generateAnalytics(String goalId) async {
    return GoalAnalyticsService(this).analyze(goalId);
  }

  @override
  Future<Map<String, dynamic>> generateSummary() async {
    final goals = await loadGoals();
    double totalTarget = 0;
    double totalSaved = 0;
    int active = 0;
    int completed = 0;
    int archived = 0;

    for (final g in goals) {
      totalTarget += g.targetAmount;
      totalSaved += g.currentAmount;
      switch (g.status) {
        case 'completed':
          completed++;
          break;
        case 'archived':
          archived++;
          break;
        default:
          active++;
      }
    }

    return {
      'totalGoals': goals.length,
      'activeGoals': active,
      'completedGoals': completed,
      'archivedGoals': archived,
      'totalTargetAmount': totalTarget,
      'totalSavedAmount': totalSaved,
      'overallProgress': totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0,
    };
  }

  // Template APIs
  Future<List<GoalTemplateModel>> _readCustomTemplates() async {
    final raw = _prefs?.getString(_templatesKey);
    if (raw == null || raw.isEmpty) return List.of(_memoryCustomTemplates);
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((item) {
        final map = item as Map<String, dynamic>;
        return GoalTemplateModel(
          uuid: map['uuid'] as String,
          title: map['title'] as String,
          category: map['category'] as String,
          suggestedAmount: (map['suggestedAmount'] as num?)?.toDouble(),
          description: map['description'] as String?,
          commonMilestones: List<String>.from(map['commonMilestones'] as List? ?? []),
        );
      }).toList();
    } catch (_) {
      return List.of(_memoryCustomTemplates);
    }
  }

  Future<void> _writeCustomTemplates(List<GoalTemplateModel> templates) async {
    _memoryCustomTemplates
      ..clear()
      ..addAll(templates);
    if (_prefs != null) {
      final payload = templates
          .map(
            (t) => {
              'uuid': t.uuid,
              'title': t.title,
              'category': t.category,
              'suggestedAmount': t.suggestedAmount,
              'description': t.description,
              'commonMilestones': t.commonMilestones,
            },
          )
          .toList();
      await _prefs.setString(_templatesKey, jsonEncode(payload));
    }
  }

  @override
  Future<List<GoalTemplateModel>> loadTemplates() async {
    final custom = await _readCustomTemplates();
    return [..._builtInTemplates, ...custom];
  }

  @override
  Future<void> createTemplate(GoalTemplateModel template) async {
    final custom = await _readCustomTemplates();
    final item = GoalTemplateModel(
      uuid: template.uuid.isEmpty ? _uuid.v4() : template.uuid,
      title: template.title,
      category: template.category,
      suggestedAmount: template.suggestedAmount,
      description: template.description,
      commonMilestones: template.commonMilestones,
    );
    custom.removeWhere((t) => t.uuid == item.uuid);
    custom.add(item);
    await _writeCustomTemplates(custom);
  }

  @override
  Future<void> deleteTemplate(String templateId) async {
    final custom = await _readCustomTemplates();
    custom.removeWhere((t) => t.uuid == templateId);
    await _writeCustomTemplates(custom);
  }

  @override
  Future<void> applyTemplate(String templateId) async {
    final templates = await loadTemplates();
    final template = templates.where((t) => t.uuid == templateId).firstOrNull;
    if (template == null) return;

    final now = DateTime.now();
    final target = template.suggestedAmount ?? 10000.0;
    final goalId = _uuid.v4();
    final goal = GoalEntity(
      uuid: goalId,
      ownerId: _currentUserId,
      title: template.title,
      description: template.description,
      targetAmount: target,
      currentAmount: 0.0,
      currency: 'INR',
      startDate: now,
      deadline: now.add(const Duration(days: 180)),
      status: 'active',
      priority: 3,
      category: template.category,
      createdAt: now,
      updatedAt: now,
      syncStatus: 'pending',
    );
    await saveGoal(goal);

    final count = template.commonMilestones.length;
    for (int i = 0; i < count; i++) {
      final stepTarget = target * ((i + 1) / count);
      await addMilestone(
        MilestoneEntity(
          uuid: _uuid.v4(),
          goalId: goalId,
          title: template.commonMilestones[i],
          targetAmount: double.parse(stepTarget.toStringAsFixed(2)),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  Future<void> _recordHistory({
    required String goalId,
    required String action,
    String? oldValue,
    String? newValue,
  }) async {
    if (_isar == null) return;
    final history = GoalHistoryModel()
      ..uuid = _uuid.v4()
      ..goalId = goalId
      ..action = action
      ..oldValue = oldValue
      ..newValue = newValue
      ..timestamp = DateTime.now();
    await _isar.writeTxn(() => _isar.goalHistoryModels.put(history));
  }

  // Synchronization APIs
  @override
  Future<void> synchronizeGoals() async {
    if (_syncPaused) return;
    _emitSyncStatus(
      GoalSyncStatus(
        isSyncing: true,
        lastSyncAt: _syncStatus.lastSyncAt,
        pendingItems: _syncStatus.pendingItems,
      ),
    );
    try {
      await _remoteDatasource.synchronize();
      await _syncService?.triggerSync();
      _emitSyncStatus(
        GoalSyncStatus(
          isSyncing: false,
          lastSyncAt: DateTime.now(),
          pendingItems: 0,
        ),
      );
    } catch (e) {
      _emitSyncStatus(
        GoalSyncStatus(
          isSyncing: false,
          lastSyncAt: _syncStatus.lastSyncAt,
          pendingItems: _syncStatus.pendingItems,
          error: e.toString(),
        ),
      );
    }
  }

  @override
  Future<void> pauseSynchronization() async {
    _syncPaused = true;
    _emitSyncStatus(_syncStatus);
  }

  @override
  Future<void> resumeSynchronization() async {
    _syncPaused = false;
    await synchronizeGoals();
  }

  @override
  Future<GoalSyncStatus> getSynchronizationStatus() async => _syncStatus;

  @override
  Stream<GoalSyncStatus> watchSynchronization() {
    late final StreamController<GoalSyncStatus> controller;
    StreamSubscription<GoalSyncStatus>? sub;
    controller = StreamController<GoalSyncStatus>(
      onListen: () {
        controller.add(_syncStatus);
        sub = _syncStatusController.stream.listen(controller.add);
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> synchronize() => synchronizeGoals();
}
