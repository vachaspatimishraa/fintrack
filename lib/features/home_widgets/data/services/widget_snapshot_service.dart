import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/features/accounts/domain/entities/account_entity.dart';
import 'package:fintrack/features/transactions/domain/entities/category_entity.dart';

/// Persists offline wallet & ordered app category snapshots in SharedPreferences
/// for Android AppWidget rendering and triggers native `WalletWidgetProvider` refreshes.
class WidgetSnapshotService {
  static const String accountsSnapshotKey = 'widget_accounts_snapshot';
  static const String categoriesSnapshotKey = 'widget_categories_snapshot';
  static const String themeSnapshotKey = 'widget_theme_snapshot';
  static const MethodChannel _channel = MethodChannel('com.fintrack.app/home_widgets');

  final SharedPreferences _prefs;
  final Future<void> Function()? _onRefreshWidgets;

  WidgetSnapshotService(
    this._prefs, {
    Future<void> Function()? onRefreshWidgets,
  }) : _onRefreshWidgets = onRefreshWidgets;

  Future<void> writeWalletsSnapshot(
    List<AccountEntity> accounts, {
    String currencySymbol = '₹',
  }) async {
    final activeAccounts = accounts
        .where((a) => !a.isDeleted && !a.isArchived)
        .map(
          (a) => {
            'uuid': a.uuid,
            'name': a.name,
            'type': a.type,
            'balance': a.balance,
            'currencySymbol': currencySymbol,
          },
        )
        .toList(growable: false);

    await _prefs.setString(accountsSnapshotKey, jsonEncode(activeAccounts));
    await refreshWidgets();
  }

  /// Writes app categories strictly in their repository `order`, deduplicating
  /// by name so duplicate options never appear.
  Future<void> writeCategoriesSnapshot(List<CategoryEntity> categories) async {
    List<Map<String, String>> orderedForType(String type) {
      final filtered = categories
          .where((c) => !c.isDeleted && c.type == type)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
      final seen = <String>{};
      final unique = <Map<String, String>>[];
      for (final c in filtered) {
        final key = c.name.trim().toLowerCase();
        if (key.isEmpty || !seen.add(key)) continue;
        unique.add({
          'name': c.name.trim(),
          'icon': c.icon,
        });
      }
      return unique;
    }

    await _prefs.setString(
      categoriesSnapshotKey,
      jsonEncode({
        'income': orderedForType('income'),
        'expense': orderedForType('expense'),
      }),
    );
  }

  /// Persists the app's themeMode ('system'|'light'|'dark'|'amoled') and amoledMode
  /// so native home-screen widgets and popups render with the exact active app theme.
  Future<void> writeThemeSnapshot({
    required String themeMode,
    required bool amoledMode,
  }) async {
    await _prefs.setString(
      themeSnapshotKey,
      jsonEncode({
        'themeMode': themeMode,
        'amoledMode': amoledMode,
      }),
    );
    await refreshWidgets();
  }

  Future<void> refreshWidgets() async {
    if (_onRefreshWidgets != null) {
      await _onRefreshWidgets();
      return;
    }

    try {
      await _channel.invokeMethod<void>('refreshWidgets');
    } on MissingPluginException {
      // Ignored cleanly in unit/widget tests or non-Android platforms.
    } on PlatformException {
      // Native channel unavailable during headless shutdown or non-widget hosts.
    }
  }
}
