import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack_admin/main.dart';

void main() {
  testWidgets('Admin login screen renders cleanly', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(const FinTrackAdminApp());
    await tester.pumpAndSettle();
    expect(find.text('FinTrack Admin'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
