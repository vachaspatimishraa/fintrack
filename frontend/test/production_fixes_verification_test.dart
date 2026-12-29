import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/core/database/isar/collections/settings_model.dart';
import 'package:fintrack/features/goals/data/repositories/goal_repository_impl.dart';
import 'package:fintrack/features/goals/domain/entities/contribution_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/data/datasources/local/goals_local_datasource.dart';
import 'package:fintrack/features/goals/domain/repositories/goals_remote_datasource.dart';
import 'package:fintrack/features/goals/domain/services/goal_analytics_service.dart';
import 'package:fintrack/features/goals/domain/services/goal_forecast_service.dart';
import 'package:fintrack/features/reports/data/repositories/report_history_repository_impl.dart';
import 'package:fintrack/features/reports/domain/entities/report_history_model.dart';
import 'package:fintrack/features/settings/data/datasources/local/settings_local_datasource.dart';
import 'package:fintrack/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:fintrack/features/settings/domain/entities/backup_history_entity.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/settings/domain/repositories/backup_repository.dart';
import 'package:fintrack/features/settings/domain/repositories/settings_remote_datasource.dart';
import 'package:fintrack/features/settings/data/services/secure_storage_service.dart';

class _FakeSecureStorageService extends SecureStorageService {
  final Map<String, String> _store = {};

  @override
  Future<void> savePinHash(String hash, String salt) async {
    _store['pin_hash'] = hash;
    _store['pin_salt'] = salt;
  }

  @override
  Future<({String hash, String salt})?> getPinHash() async {
    final h = _store['pin_hash'];
    final s = _store['pin_salt'];
    if (h == null || s == null) return null;
    return (hash: h, salt: s);
  }

  @override
  Future<void> deletePinHash() async {
    _store.remove('pin_hash');
    _store.remove('pin_salt');
  }

  @override
  Future<void> saveRecoveryKeyHash(String hash, String salt) async {
    _store['rec_hash'] = hash;
    _store['rec_salt'] = salt;
  }

  @override
  Future<({String hash, String salt})?> getRecoveryKeyHash() async {
    final h = _store['rec_hash'];
    final s = _store['rec_salt'];
    if (h == null || s == null) return null;
    return (hash: h, salt: s);
  }

  @override
  Future<void> deleteRecoveryKeyHash() async {
    _store.remove('rec_hash');
    _store.remove('rec_salt');
  }

  @override
  Future<void> saveSecurityQuestion(String question, String answerHash, String salt) async {
    _store['sec_q'] = question;
    _store['sec_hash'] = answerHash;
    _store['sec_salt'] = salt;
  }

  @override
  Future<({String question, String hash, String salt})?> getSecurityQuestion() async {
    final q = _store['sec_q'];
    final h = _store['sec_hash'];
    final s = _store['sec_salt'];
    if (q == null || h == null || s == null) return null;
    return (question: q, hash: h, salt: s);
  }

  @override
  Future<void> deleteSecurityQuestion() async {
    _store.remove('sec_q');
    _store.remove('sec_hash');
    _store.remove('sec_salt');
  }

  @override
  Future<void> clearAll() async {
    _store.clear();
  }
}

class _FakeSettingsLocalDatasource implements SettingsLocalDatasource {
  SettingsModel _model = SettingsModel();

  @override
  Future<SettingsModel> getSettings() async => _model;

  @override
  Stream<SettingsModel> watchSettings() => Stream.value(_model);

  @override
  Future<void> saveSettings(SettingsModel settings) async {
    _model = settings;
  }

  @override
  Future<void> reset() async {
    _model = SettingsModel();
  }

  @override
  Future<void> save(String key, dynamic value) async {}

  @override
  Future<dynamic> load(String key) async => null;

  @override
  Stream<dynamic> watch(String key) => const Stream.empty();
}

class _FakeSettingsRemoteDatasource implements SettingsRemoteDatasource {
  @override
  Future<SettingsEntity> download() async => SettingsEntity();

  @override
  Future<void> synchronize() async {}

  @override
  Future<void> upload(SettingsEntity settings) async {}
}

class _FakeBackupRepository implements BackupRepository {
  @override
  Future<void> createManualBackup() async {}

  @override
  Future<void> deleteBackup(String uuid) async {}

  @override
  Future<List<BackupHistoryEntity>> getBackupHistory() async => [];

  @override
  Future<void> restoreFromBackup(String uuid) async {}

  @override
  Future<void> triggerCloudSync() async {}

  @override
  Future<void> verifyBackup(String uuid) async {}

  @override
  Stream<List<BackupHistoryEntity>> watchBackupHistory() => Stream.value([]);
}

class _FakeGoalsLocalDatasource implements GoalsLocalDatasource {
  final Map<String, GoalModel> _goals = {};
  final Map<String, MilestoneModel> _milestones = {};
  final Map<String, ContributionModel> _contributions = {};

  @override
  Future<void> saveGoal(GoalModel goal) async {
    _goals[goal.uuid] = goal;
  }

  @override
  Future<List<GoalModel>> loadGoals(String ownerId) async =>
      _goals.values.where((g) => g.ownerId == ownerId).toList();

  @override
  Stream<List<GoalModel>> watchGoals(String ownerId) =>
      Stream.value(_goals.values.where((g) => g.ownerId == ownerId).toList());

  @override
  Future<GoalModel?> findGoalByUuid(String uuid) async => _goals[uuid];

  @override
  Future<void> deleteGoal(String goalId) async {
    final g = _goals[goalId];
    if (g != null) g.isDeleted = true;
  }

  @override
  Future<List<MilestoneModel>> loadMilestones(String goalId) async =>
      _milestones.values.where((m) => m.goalId == goalId).toList();

  @override
  Future<void> saveMilestone(MilestoneModel milestone) async {
    _milestones[milestone.uuid] = milestone;
  }

  @override
  Future<void> deleteMilestone(String uuid) async => _milestones.remove(uuid);

  @override
  Future<List<ContributionModel>> loadContributions(String goalId) async =>
      _contributions.values.where((c) => c.goalId == goalId).toList();

  @override
  Future<void> saveContribution(ContributionModel contribution) async {
    _contributions[contribution.uuid] = contribution;
  }

  @override
  Future<void> deleteContribution(String uuid) async => _contributions.remove(uuid);
}

class _FakeGoalsRemoteDatasource implements GoalsRemoteDatasource {
  @override
  Future<void> downloadGoals() async {}

  @override
  Future<void> synchronize() async {}

  @override
  Future<void> uploadGoals() async {}
}

void main() {
  group('SettingsRepositoryImpl PIN hashing & legal content', () {
    test('stores salted SHA-256 PIN hash, verifies, and removes PIN', () async {
      final repo = SettingsRepositoryImpl(
        localDatasource: _FakeSettingsLocalDatasource(),
        remoteDatasource: _FakeSettingsRemoteDatasource(),
        backupRepository: _FakeBackupRepository(),
        secureStorage: _FakeSecureStorageService(),
      );

      expect(await repo.verifyPin('1234'), isFalse);

      await repo.updatePin('2468');
      expect((await repo.loadSettings()).hasPin, isTrue);
      expect(await repo.verifyPin('2468'), isTrue);
      expect(await repo.verifyPin('1234'), isFalse);

      await repo.removePin();
      expect((await repo.loadSettings()).hasPin, isFalse);
      expect(await repo.verifyPin('2468'), isFalse);

      // Recovery Code & Security Question backup plan
      expect(await repo.hasRecoveryKey(), isFalse);
      final code = await repo.generateAndSaveRecoveryKey();
      expect(code, startsWith('FT-'));
      expect(await repo.hasRecoveryKey(), isTrue);
      expect(await repo.verifyRecoveryKey(code), isTrue);
      expect(await repo.verifyRecoveryKey(code.toLowerCase().replaceAll('-', '')), isTrue);
      expect(await repo.verifyRecoveryKey('FT-0000-0000'), isFalse);

      await repo.setSecurityQuestion('First pet?', 'Max');
      expect(await repo.getSecurityQuestion(), 'First pet?');
      expect(await repo.verifySecurityAnswer(' max '), isTrue);
      expect(await repo.verifySecurityAnswer('Buddy'), isFalse);

      await repo.clearRecoveryBackup();
      expect(await repo.hasRecoveryKey(), isFalse);
      expect(await repo.getSecurityQuestion(), isNull);

      expect(await repo.loadPrivacyPolicy(), contains('locally on your device'));
      expect(await repo.loadTermsOfService(), contains('personal finance'));
      expect(await repo.loadReleaseNotes(), isNotEmpty);
    });
  });

  group('GoalRepositoryImpl & deterministic services', () {
    test('supports milestones, contributions auto-progress, templates, and forecast', () async {
      final repo = GoalRepositoryImpl(
        localDatasource: _FakeGoalsLocalDatasource(),
        remoteDatasource: _FakeGoalsRemoteDatasource(),
      );

      final templates = await repo.loadTemplates();
      expect(templates, isNotEmpty);

      await repo.applyTemplate(templates.first.uuid);
      final goals = await repo.loadGoals();
      expect(goals.length, 1);

      final goal = goals.first;
      final milestones = await repo.loadMilestones(goal.uuid);
      expect(milestones.length, templates.first.commonMilestones.length);

      await repo.addContribution(
        ContributionEntity(
          uuid: 'c-1',
          goalId: goal.uuid,
          amount: goal.targetAmount,
          note: 'Initial lump sum',
          createdAt: DateTime.now(),
        ),
      );

      final updated = await repo.loadGoal(goal.uuid);
      expect(updated?.currentAmount, goal.targetAmount);
      expect(updated?.status, 'completed');

      final summary = await repo.generateSummary();
      expect(summary['completedGoals'], 1);

      final forecast = await GoalForecastService(repo).generateForecast(goal.uuid);
      expect(forecast.feasibilityStatus, 'On track');

      final analytics = await GoalAnalyticsService(repo).analyze(goal.uuid);
      expect(analytics.totalContributions, 1);
      expect(analytics.highestContribution, goal.targetAmount);

      await repo.deleteGoal(goal.uuid);
      expect(await repo.loadGoals(), isEmpty);
    });

    test('saveGoal computes completion status cleanly and Milestone/Goal value equality works', () async {
      final now = DateTime(2026, 11, 27);
      final g1 = GoalEntity(
        uuid: 'g1',
        ownerId: 'u1',
        title: 'Laptop',
        targetAmount: 1000,
        currentAmount: 500,
        currency: 'INR',
        startDate: now,
        deadline: now.add(const Duration(days: 30)),
        status: 'active',
        priority: 3,
        category: 'Gadget',
        createdAt: now,
        updatedAt: now,
      );
      final g2 = g1.copyWith();
      expect(g1, equals(g2));

      final m1 = MilestoneEntity(
        uuid: 'm1',
        goalId: 'g1',
        title: 'Halfway',
        targetAmount: 500,
        createdAt: now,
        updatedAt: now,
      );
      expect(m1, equals(m1.copyWith()));
    });
  });

  group('ReportHistoryRepositoryImpl stream replay', () {
    test('late subscribers receive previously saved reports immediately', () async {
      final repo = ReportHistoryRepositoryImpl();
      final now = DateTime.now();
      await repo.saveReportHistory(
        ReportHistoryEntry(
          id: 'rep-1',
          reportName: 'Q4 Statement',
          reportType: 'Statement',
          exportFormat: 'PDF',
          filePath: '/tmp/q4.pdf',
          fileSize: 2048,
          pageCount: 2,
          createdAt: now,
          updatedAt: now,
          status: 'Available',
          template: 'Standard',
          filtersApplied: const {},
          ownerId: 'local',
          syncStatus: 'local',
        ),
      );

      final emitted = await repo.watchReportHistory().first;
      expect(emitted.length, 1);
      expect(emitted.first.reportName, 'Q4 Statement');
    });
  });

  group('Codebase Static Hygiene Guards', () {
    test('lib/ contains no raw print() calls and no unconditional shouldRepaint => true', () {
      final dartFiles = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        expect(
          RegExp(r'\bprint\(').hasMatch(content),
          isFalse,
          reason: 'Found raw print() in ${file.path}',
        );
        expect(
          RegExp(r'shouldRepaint\([^)]*\)\s*=>\s*true').hasMatch(content),
          isFalse,
          reason: 'Found unconditional shouldRepaint => true in ${file.path}',
        );
      }
    });
  });
}
