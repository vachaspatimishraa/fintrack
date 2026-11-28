import 'package:flutter/material.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/core/theme/dynamic_color_service.dart';
import 'package:fintrack/core/theme/theme_service.dart';

ThemeData get lightTheme => ThemeService.getTheme(
      SettingsEntity(themeMode: 'light'),
      DynamicColorService.getFallbackColorScheme(Brightness.light),
    );
