import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fintrack/core/router/app_router.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';
import 'package:fintrack/core/theme/theme_service.dart';
import 'package:fintrack/core/theme/dynamic_color_service.dart';
import 'package:fintrack/core/utils/localization_service.dart';
import 'package:fintrack/core/database/isar_initialization_service.dart';
import 'package:fintrack/core/config/supabase_config_service.dart';
import 'package:fintrack/core/services/app_initializer.dart';

import 'package:fintrack/features/settings/presentation/widgets/authentication_guard.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/home_widgets/providers/home_widget_provider.dart';
export 'package:fintrack/features/home_widgets/data/services/widget_background_entrypoint.dart'
    show widgetBackgroundEntrypoint;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final isarService = IsarInitializationService();
  final supabaseService = SupabaseConfigService();
  final initializer = AppInitializer(isarService, supabaseService);
  
  final prefs = await initializer.initialize();
  
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const FinTrackApp(),
    ),
  );
}

class FinTrackApp extends ConsumerStatefulWidget {
  const FinTrackApp({super.key});

  @override
  ConsumerState<FinTrackApp> createState() => _FinTrackAppState();
}

class _FinTrackAppState extends ConsumerState<FinTrackApp> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(homeWidgetRepositoryProvider).flushPendingWidgetTransactions();
    });
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        ref.read(homeWidgetRepositoryProvider).flushPendingWidgetTransactions();
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(homeWidgetSyncCoordinatorProvider);
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final settingsAsync = ref.watch(settingsProvider);
    final locale = ref.watch(localeProvider);

    final settings = settingsAsync.value ?? SettingsEntity();

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        ColorScheme lightColorScheme;
        ColorScheme darkColorScheme;

        if (settings.dynamicColor && lightDynamic != null && darkDynamic != null) {
          lightColorScheme = lightDynamic.harmonized();
          darkColorScheme = darkDynamic.harmonized();
        } else {
          lightColorScheme = DynamicColorService.getFallbackColorScheme(Brightness.light);
          darkColorScheme = DynamicColorService.getFallbackColorScheme(Brightness.dark);
        }

        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'FinTrack',
          theme: ThemeService.getTheme(settings, lightColorScheme),
          darkTheme: ThemeService.getTheme(settings, darkColorScheme),
          themeMode: themeMode,
          routerConfig: router,
          locale: locale,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: LocalizationService.getSupportedLocales(),
          builder: (context, child) {
            return AuthenticationGuard(
              child: child!,
            );
          },
        );
      },
    );
  }
}
