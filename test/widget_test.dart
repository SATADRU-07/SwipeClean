import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipeclean/app/app.dart';

void main() {
  testWidgets('SwipeClean splash screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: SwipeCleanApp()));
    expect(find.text('Swipe. Keep. Delete. Reclaim Space.'), findsOneWidget);
  });
}
