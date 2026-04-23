import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:signspeaks/main.dart';

void main() {
  testWidgets('SignSpeaks boots to home title', (WidgetTester tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const SignSpeaksApp());
    // Avoid pumpAndSettle: Lottie/sign previews schedule unbounded animations.
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.textContaining('SignSpeaks').evaluate().isNotEmpty) break;
    }
    expect(find.textContaining('SignSpeaks'), findsWidgets);
  });
}
