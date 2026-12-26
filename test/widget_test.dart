import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swipeclean/app/app.dart';
import 'package:swipeclean/core/services/preferences_service.dart';

void main() {
  testWidgets('SwipeClean splash screen renders', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const SwipeCleanApp(),
      ),
    );

    expect(find.text('Swipe. Keep. Delete. Reclaim Space.'), findsOneWidget);
    // Advance past the splash screen navigation delay so no pending timers remain.
    await tester.pump(const Duration(milliseconds: 1600));
  });
}
