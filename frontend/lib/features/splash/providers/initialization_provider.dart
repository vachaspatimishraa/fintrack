import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/core/database/isar_initialization_service.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/services/app_initializer.dart';

final isarInitializationServiceProvider = Provider<IsarInitializationService>((ref) {
  return IsarInitializationService();
});

final backendConfigServiceProvider = Provider<BackendConfigService>((ref) {
  return BackendConfigService();
});

final appInitializerProvider = Provider<AppInitializer>((ref) {
  final isar = ref.watch(isarInitializationServiceProvider);
  final backend = ref.watch(backendConfigServiceProvider);
  return AppInitializer(isar, backend);
});

// Provider that holds the initialized SharedPreferences instance
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});
