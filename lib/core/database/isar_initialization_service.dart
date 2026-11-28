import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/core/database/isar/collections/transaction_model.dart';
import 'package:fintrack/core/database/isar/collections/sync_queue_item.dart';
import 'package:fintrack/core/database/isar/collections/category_model.dart';
import 'package:fintrack/core/database/isar/collections/receipt_model.dart';
import 'package:fintrack/core/database/isar/collections/budget_model.dart';
import 'package:fintrack/core/database/isar/collections/budget_recommendation_model.dart';
import 'package:fintrack/core/database/isar/collections/settings_model.dart';
import 'package:fintrack/core/database/isar/collections/backup_history_model.dart';
import 'package:fintrack/core/database/isar/collections/goal_model.dart';
import 'package:fintrack/core/database/isar/collections/report_history_collection.dart';

import 'package:flutter/foundation.dart';

class IsarInitializationService {
  static final IsarInitializationService _instance = IsarInitializationService._internal();
  factory IsarInitializationService() => _instance;
  IsarInitializationService._internal();

  Isar? _isar;

  Isar get isar {
    if (_isar == null) {
      throw StateError('Isar database has not been initialized yet.');
    }
    return _isar!;
  }

  Future<void> initialize() async {
    if (_isar != null) return;
    
    String? path;
    if (!kIsWeb) {
      final dir = await getApplicationDocumentsDirectory();
      path = dir.path;
    }
    
    _isar = await Isar.open(
      [
        AccountModelSchema,
        TransactionModelSchema,
        SyncQueueItemSchema,
        CategoryModelSchema,
        ReceiptModelSchema,
        BudgetModelSchema,
        BudgetCategoryModelSchema,
        BudgetHistoryModelSchema,
        BudgetAlertModelSchema,
        BudgetRecommendationModelSchema,
        SettingsModelSchema,
        BackupHistoryModelSchema,
        GoalModelSchema,
        MilestoneModelSchema,
        ContributionModelSchema,
        GoalHistoryModelSchema,
        ReportHistoryCollectionSchema,
      ],
      directory: path ?? '',
    );
  }
}
