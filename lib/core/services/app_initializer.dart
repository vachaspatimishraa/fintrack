import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/core/config/supabase_config_service.dart';
import 'package:fintrack/core/database/isar_initialization_service.dart';

class AppInitializer {
  final IsarInitializationService _isarService;
  final SupabaseConfigService _supabaseService;

  AppInitializer(this._isarService, this._supabaseService);

  Future<SharedPreferences> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    if (SupabaseConfigService.isConfigured) {
      try {
        await _supabaseService.initialize().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw TimeoutException('Supabase initialization timed out.');
          },
        );
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Supabase initialization skipped (offline/error): $e');
        }
      }
    }

    await _isarService.initialize();

    return prefs;
  }
}
