import 'package:flutter/material.dart';
import 'package:fintrack/core/constants/colors.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';

class ThemeService {
  static ThemeData getTheme(SettingsEntity settings, ColorScheme colorScheme) {
    final bool isDark = colorScheme.brightness == Brightness.dark;
    final bool isAmoled = isDark && settings.amoledMode;
    
    // Widget-style crisp surfaces & flat borders
    final Color surfaceColor = isAmoled ? Colors.black : colorScheme.surface;

    final Color scaffoldBackgroundColor = isAmoled
        ? Colors.black
        : (isDark ? AppColors.darkBackground : AppColors.widgetSurfaceAlt);

    final Color widgetCardBorder = isAmoled
        ? Colors.grey.shade900
        : (isDark ? AppColors.widgetDarkBorder : AppColors.widgetBorder);

    final Color widgetInputFill = isAmoled
        ? const Color(0xFF0A0A0A)
        : (isDark ? AppColors.widgetDarkInputBg : AppColors.widgetSurfaceAlt);

    final Color widgetInputStroke = isDark
        ? AppColors.widgetDarkBorder
        : AppColors.widgetInputBorder;

    final ColorScheme activeColorScheme = colorScheme.copyWith(
      surface: surfaceColor,
      outlineVariant: widgetCardBorder,
      surfaceContainer: isAmoled ? Colors.black : colorScheme.surfaceContainer,
      surfaceContainerHigh: isAmoled ? Colors.black : colorScheme.surfaceContainerHigh,
      surfaceContainerHighest: isAmoled ? Colors.black : colorScheme.surfaceContainerHighest,
      surfaceContainerLow: isAmoled ? Colors.black : colorScheme.surfaceContainerLow,
      surfaceContainerLowest: isAmoled ? Colors.black : colorScheme.surfaceContainerLowest,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: activeColorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: activeColorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(
          color: activeColorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: widgetCardBorder,
            width: 1.0,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: widgetInputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: widgetInputStroke,
            width: 1.0,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: widgetInputStroke,
            width: 1.0,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? AppColors.emerald : AppColors.widgetSlate,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? AppColors.emerald : AppColors.widgetSlate,
          foregroundColor: isDark ? AppColors.widgetSlate : Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide.none,
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: activeColorScheme.outlineVariant,
        thickness: 1.0,
      ),
      visualDensity: _getVisualDensity(settings.displayDensity),
    );
  }

  static VisualDensity _getVisualDensity(String density) {
    switch (density) {
      case 'compact':
        return VisualDensity.compact;
      case 'expanded':
        return const VisualDensity(horizontal: 2, vertical: 2);
      default:
        return VisualDensity.comfortable;
    }
  }
}
