import 'package:flutter_test/flutter_test.dart';

import 'package:eco_halal_tracker_app/main.dart';

void main() {
  testWidgets('Eco-Halal Tracker shows setup state when Firebase is missing',
      (tester) async {
    await tester.pumpWidget(
      const EcoHalalTrackerApp(
        firebaseReady: false,
        firebaseError: 'Missing Firebase config',
      ),
    );

    expect(find.text('Firebase setup needed'), findsOneWidget);

    final preview = find.text('Preview app without Firebase');
    await tester.ensureVisible(preview);
    await tester.tap(preview);
    await tester.pumpAndSettle();

    expect(find.text('Eco-Halal Tracker'), findsOneWidget);
    expect(find.text('Daily Log'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
