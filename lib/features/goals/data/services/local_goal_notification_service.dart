import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:fintrack/features/goals/domain/entities/goal_entity.dart';
import 'package:fintrack/features/goals/domain/entities/goal_reminder_model.dart';
import 'package:fintrack/features/goals/domain/entities/milestone_entity.dart';
import 'package:fintrack/features/goals/domain/services/goal_notification_service.dart';

/// Offline-first local notification implementation for [GoalNotificationService].
class LocalGoalNotificationService implements GoalNotificationService {
  static const String _channelId = 'fintrack_goals_channel';
  static const String _channelName = 'Goal Reminders & Milestones';
  static const String _channelDescription =
      'Notifications for savings goal reminders and milestone achievements';

  final FlutterLocalNotificationsPlugin _plugin;
  final bool _enablePlatformNotifications;
  final StreamController<GoalNotificationEvent> _eventController =
      StreamController<GoalNotificationEvent>.broadcast();

  final Map<String, GoalReminderModel> _scheduledReminders = {};
  bool _initialized = false;

  LocalGoalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    bool enablePlatformNotifications = true,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _enablePlatformNotifications = enablePlatformNotifications;

  @override
  Stream<GoalNotificationEvent> get events => _eventController.stream;

  Map<String, GoalReminderModel> get scheduledReminders =>
      Map<String, GoalReminderModel>.unmodifiable(_scheduledReminders);

  static int notificationIdForKey(String key) {
    // Deterministic positive 31-bit FNV-1a hash for plugin notification IDs.
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  static DateTimeComponents? repeatComponentForInterval(String repeatInterval) {
    switch (repeatInterval.toLowerCase()) {
      case 'daily':
        return DateTimeComponents.time;
      case 'weekly':
        return DateTimeComponents.dayOfWeekAndTime;
      case 'monthly':
        return DateTimeComponents.dayOfMonthAndTime;
      default:
        return null;
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized || !_enablePlatformNotifications) return;
    _initialized = true;
    try {
      tz_data.initializeTimeZones();
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );
      await _plugin.initialize(initSettings);
    } catch (e) {
      // Headless tests and unsupported platforms safely ignore plugin init failures.
      if (kDebugMode) {
        debugPrint('Goal notifications initialization skipped: $e');
      }
    }
  }

  NotificationDetails _details() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const darwinDetails = DarwinNotificationDetails();
    return const NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  @override
  Future<void> scheduleReminder(GoalReminderModel reminder) async {
    if (!reminder.isEnabled) {
      await cancelReminder(reminder.uuid);
      return;
    }

    _scheduledReminders[reminder.uuid] = reminder;
    _emit(
      GoalNotificationEvent(
        type: GoalNotificationType.reminderScheduled,
        goalId: reminder.goalId,
        title: reminder.title,
        message: reminder.message,
        timestamp: DateTime.now(),
        reminderId: reminder.uuid,
      ),
    );

    if (!_enablePlatformNotifications) return;

    await _ensureInitialized();
    try {
      final scheduledTime = tz.TZDateTime.from(reminder.scheduledDate.toUtc(), tz.UTC);
      final matchComponent = repeatComponentForInterval(reminder.repeatInterval);
      if (matchComponent == null && scheduledTime.isBefore(tz.TZDateTime.now(tz.UTC))) {
        return;
      }
      await _plugin.zonedSchedule(
        notificationIdForKey(reminder.uuid),
        reminder.title,
        reminder.message,
        scheduledTime,
        _details(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponent,
        payload: reminder.goalId,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Goal reminder schedule failed safely: $e');
      }
    }
  }

  @override
  Future<void> cancelReminder(String reminderId) async {
    final removed = _scheduledReminders.remove(reminderId);
    _emit(
      GoalNotificationEvent(
        type: GoalNotificationType.reminderCancelled,
        goalId: removed?.goalId ?? '',
        title: removed?.title ?? 'Goal Reminder',
        message: 'Reminder cancelled',
        timestamp: DateTime.now(),
        reminderId: reminderId,
      ),
    );

    if (!_enablePlatformNotifications) return;

    await _ensureInitialized();
    try {
      await _plugin.cancel(notificationIdForKey(reminderId));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Goal reminder cancel failed safely: $e');
      }
    }
  }

  @override
  Future<void> notifyMilestoneReached({
    required GoalEntity goal,
    required MilestoneEntity milestone,
  }) async {
    // Log- and privacy-safe: omit currency values and notes.
    final title = 'Milestone Reached';
    final message = '${goal.title}: "${milestone.title}" completed!';
    _emit(
      GoalNotificationEvent(
        type: GoalNotificationType.milestoneReached,
        goalId: goal.uuid,
        title: title,
        message: message,
        timestamp: DateTime.now(),
        milestoneId: milestone.uuid,
      ),
    );

    await _showImmediate(
      idKey: 'milestone_${milestone.uuid}',
      title: title,
      body: message,
      payload: goal.uuid,
    );
  }

  @override
  Future<void> notifyGoalCompleted({required GoalEntity goal}) async {
    final title = 'Goal Completed';
    final message = 'Congratulations! "${goal.title}" is now complete.';
    _emit(
      GoalNotificationEvent(
        type: GoalNotificationType.goalCompleted,
        goalId: goal.uuid,
        title: title,
        message: message,
        timestamp: DateTime.now(),
      ),
    );

    await _showImmediate(
      idKey: 'goal_${goal.uuid}',
      title: title,
      body: message,
      payload: goal.uuid,
    );
  }

  Future<void> _showImmediate({
    required String idKey,
    required String title,
    required String body,
    required String payload,
  }) async {
    if (!_enablePlatformNotifications) return;
    await _ensureInitialized();
    try {
      await _plugin.show(
        notificationIdForKey(idKey),
        title,
        body,
        _details(),
        payload: payload,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Goal notification show failed safely: $e');
      }
    }
  }

  void _emit(GoalNotificationEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  void dispose() {
    _eventController.close();
  }
}
