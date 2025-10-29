import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_tracker/app/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: ShiftTrackerApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('ShiftTracker'), findsWidgets);
    expect(find.text('Добро пожаловать'), findsOneWidget);
    expect(find.text('Flutter Project Initialized'), findsOneWidget);
  });
}
