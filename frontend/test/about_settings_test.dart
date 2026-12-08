import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/features/settings/domain/entities/app_information_entity.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/settings/presentation/screens/about_screen.dart';
import 'package:fintrack/features/settings/providers/about_provider.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';

void main() {
  group('About Settings', () {
    test('AppInformationEntity should store fields correctly', () {
      final date = DateTime.now();
      final entity = AppInformationEntity(
        appName: 'FinTrack',
        packageName: 'com.fintrack.app',
        version: '1.0.0',
        buildNumber: '100',
        buildDate: date,
      );

      expect(entity.appName, 'FinTrack');
      expect(entity.version, '1.0.0');
      expect(entity.releaseChannel, 'Stable');
      expect(entity.buildDate, date);
    });

    testWidgets('AboutScreen shows Elvyntra attribution and legal rows', (tester) async {
      final info = AppInformationEntity(
        appName: 'FinTrack',
        packageName: 'com.fintrack.app',
        version: '1.0.0',
        buildNumber: '1',
        buildDate: DateTime(2026, 11, 28),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appInformationProvider.overrideWith((_) async => info),
            settingsProvider.overrideWith((_) => Stream.value(const SettingsEntity())),
          ],
          child: const MaterialApp(home: AboutScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FinTrack'), findsOneWidget);
      expect(find.text('by Elvyntra'), findsOneWidget);
      expect(find.text('Developed by'), findsOneWidget);
      expect(find.text('Elvyntra'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('© 2026 Elvyntra'), 300);
      expect(find.text('© 2026 Elvyntra'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);
    });
  });
}
