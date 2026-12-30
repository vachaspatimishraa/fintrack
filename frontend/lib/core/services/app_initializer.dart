import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/core/database/isar_initialization_service.dart';
import 'package:fintrack/core/network/api_client.dart';

class AppInitializer {
  final IsarInitializationService _isarService;
  final BackendConfigService _backendService;

  AppInitializer(this._isarService, this._backendService);

  Future<SharedPreferences> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    try {
      await _backendService.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('Backend session restore timed out.');
        },
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Backend client initialization skipped (offline/error): $e');
      }
    }

    await _isarService.initialize();

    if (BackendConfigService.isConfigured) {
      unawaited(BackendConfigService.warmUp());
    }

    return prefs;
  }
}
