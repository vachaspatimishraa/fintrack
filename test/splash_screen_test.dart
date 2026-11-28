import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/features/splash/presentation/controllers/splash_controller.dart';
import 'package:fintrack/features/splash/presentation/screens/splash_screen.dart';

class _NoopSplashController implements SplashController {
  bool called = false;

  @override
  Future<void> handleAppStartup(BuildContext context) async {
    called = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('SplashScreen renders brand logo, tagline, semantics, and progress in light & dark modes',
      (tester) async {
    final controller = _NoopSplashController();

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splashControllerProvider.overrideWithValue(controller),
        ],
        child: const MaterialApp(home: SplashScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(controller.called, isTrue);
    expect(find.text('FinTrack'), findsOneWidget);
    expect(find.text('Track Smarter. Spend Mindfully.'), findsOneWidget);
    expect(find.text('Offline-First Personal Ledger'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.bySemanticsLabel('FinTrack loading screen'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1340, 800));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splashControllerProvider.overrideWithValue(controller),
        ],
        child: MaterialApp(
          themeMode: ThemeMode.dark,
          darkTheme: ThemeData.dark(),
          home: const SplashScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('FinTrack'), findsOneWidget);
  });
}
