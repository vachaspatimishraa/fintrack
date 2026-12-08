import 'package:fintrack/core/utils/collection_equality.dart';

class SettingsEntity {
  final String themeMode; // system, light, dark, amoled
  final bool dynamicColor;
  final bool amoledMode;
  final String currency;
  final String language;
  
  // Security & Privacy
  final bool appLockEnabled;
  final bool biometricEnabled;
  final bool hasPin;
  final String sessionTimeout; // immediately, 1_min, 5_min, 15_min, 30_min, 1_hour, never
  final bool hideAccountBalances;
  final bool hideDashboardAmounts;
  final bool hideRecentTransactions;
  final bool hideAnalyticsValues;
  final bool screenshotProtectionEnabled;

  final bool backupEnabled;
  final bool syncEnabled;
  final String displayDensity; // compact, comfortable, expanded
  final bool animationEnabled;
  final String iconStyle; // rounded, outlined
  final DateTime? lastSyncAt;
  final bool developerModeEnabled;
  final Map<String, bool> featureFlags;

  const SettingsEntity({
    this.themeMode = 'system',
    this.dynamicColor = true,
    this.amoledMode = false,
    this.currency = 'INR',
    this.language = 'en',
    this.appLockEnabled = false,
    this.biometricEnabled = false,
    this.hasPin = false,
    this.sessionTimeout = '5_min',
    this.hideAccountBalances = false,
    this.hideDashboardAmounts = false,
    this.hideRecentTransactions = false,
    this.hideAnalyticsValues = false,
    this.screenshotProtectionEnabled = false,
    this.backupEnabled = true,
    this.syncEnabled = true,
    this.displayDensity = 'comfortable',
    this.animationEnabled = true,
    this.iconStyle = 'rounded',
    this.lastSyncAt,
    this.developerModeEnabled = false,
    this.featureFlags = const {},
  });

  SettingsEntity copyWith({
    String? themeMode,
    bool? dynamicColor,
    bool? amoledMode,
    String? currency,
    String? language,
    bool? appLockEnabled,
    bool? biometricEnabled,
    bool? hasPin,
    String? sessionTimeout,
    bool? hideAccountBalances,
    bool? hideDashboardAmounts,
    bool? hideRecentTransactions,
    bool? hideAnalyticsValues,
    bool? screenshotProtectionEnabled,
    bool? backupEnabled,
    bool? syncEnabled,
    String? displayDensity,
    bool? animationEnabled,
    String? iconStyle,
    DateTime? lastSyncAt,
    bool? developerModeEnabled,
    Map<String, bool>? featureFlags,
  }) {
    return SettingsEntity(
      themeMode: themeMode ?? this.themeMode,
      dynamicColor: dynamicColor ?? this.dynamicColor,
      amoledMode: amoledMode ?? this.amoledMode,
      currency: currency ?? this.currency,
      language: language ?? this.language,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      hasPin: hasPin ?? this.hasPin,
      sessionTimeout: sessionTimeout ?? this.sessionTimeout,
      hideAccountBalances: hideAccountBalances ?? this.hideAccountBalances,
      hideDashboardAmounts: hideDashboardAmounts ?? this.hideDashboardAmounts,
      hideRecentTransactions: hideRecentTransactions ?? this.hideRecentTransactions,
      hideAnalyticsValues: hideAnalyticsValues ?? this.hideAnalyticsValues,
      screenshotProtectionEnabled: screenshotProtectionEnabled ?? this.screenshotProtectionEnabled,
      backupEnabled: backupEnabled ?? this.backupEnabled,
      syncEnabled: syncEnabled ?? this.syncEnabled,
      displayDensity: displayDensity ?? this.displayDensity,
      animationEnabled: animationEnabled ?? this.animationEnabled,
      iconStyle: iconStyle ?? this.iconStyle,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      developerModeEnabled: developerModeEnabled ?? this.developerModeEnabled,
      featureFlags: featureFlags ?? this.featureFlags,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SettingsEntity &&
        other.themeMode == themeMode &&
        other.dynamicColor == dynamicColor &&
        other.amoledMode == amoledMode &&
        other.currency == currency &&
        other.language == language &&
        other.appLockEnabled == appLockEnabled &&
        other.biometricEnabled == biometricEnabled &&
        other.hasPin == hasPin &&
        other.sessionTimeout == sessionTimeout &&
        other.hideAccountBalances == hideAccountBalances &&
        other.hideDashboardAmounts == hideDashboardAmounts &&
        other.hideRecentTransactions == hideRecentTransactions &&
        other.hideAnalyticsValues == hideAnalyticsValues &&
        other.screenshotProtectionEnabled == screenshotProtectionEnabled &&
        other.backupEnabled == backupEnabled &&
        other.syncEnabled == syncEnabled &&
        other.displayDensity == displayDensity &&
        other.animationEnabled == animationEnabled &&
        other.iconStyle == iconStyle &&
        other.lastSyncAt == lastSyncAt &&
        other.developerModeEnabled == developerModeEnabled &&
        mapEquals(other.featureFlags, featureFlags);
  }

  @override
  int get hashCode => Object.hashAll([
        themeMode,
        dynamicColor,
        amoledMode,
        currency,
        language,
        appLockEnabled,
        biometricEnabled,
        hasPin,
        sessionTimeout,
        hideAccountBalances,
        hideDashboardAmounts,
        hideRecentTransactions,
        hideAnalyticsValues,
        screenshotProtectionEnabled,
        backupEnabled,
        syncEnabled,
        displayDensity,
        animationEnabled,
        iconStyle,
        lastSyncAt,
        developerModeEnabled,
        mapHashCode(featureFlags),
      ]);
}
