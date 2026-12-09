import 'dart:ui' show Size;

import 'package:car_vitals/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    // The mockup size: 390 by 844 logical pixels.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CarVitalsApp());
    await tester.pumpAndSettle();
  }

  testWidgets('Home shows the garage, both cars and Coming up', (tester) async {
    await pumpApp(tester);

    expect(find.text('Garage'), findsWidgets); // title and bottom tab
    expect(find.text('2 vehicles, 3 reminders'), findsOneWidget);
    expect(find.text('2022 Honda Civic Sport'), findsOneWidget);
    expect(find.text('Oil change due in 750 mi'), findsOneWidget);
    expect(find.text('2019 Ford F-150 XLT'), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.text('Coming up'), findsOneWidget);
    expect(find.text('Cabin air filter'), findsOneWidget);
  });

  testWidgets('Tapping a car opens its detail and Back returns', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();

    expect(find.text('Back to garage'), findsOneWidget);
    expect(find.text('48,250'), findsOneWidget);
    expect(find.text('Spent this year'), findsOneWidget);
    expect(find.text('Front brake pads'), findsOneWidget);
    expect(find.text('Add service'), findsOneWidget);

    await tester.tap(find.text('Back to garage'));
    await tester.pumpAndSettle();
    expect(find.text('Back to garage'), findsNothing);
    expect(find.text('Coming up'), findsOneWidget);
  });

  testWidgets('A car with no records shows the empty message', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2019 Ford F-150 XLT'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No service records yet. Tap Add service to log the first one.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Detail tabs switch between History and Reminders',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reminders').first);
    await tester.pumpAndSettle();
    expect(find.text('Tire rotation'), findsOneWidget);
    expect(find.text('Front brake pads'), findsNothing);

    await tester.tap(find.text('History').first);
    await tester.pumpAndSettle();
    expect(find.text('Front brake pads'), findsOneWidget);
  });

  testWidgets('Bottom bar switches tabs', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Not built yet.'), findsOneWidget);

    await tester.tap(find.text('Garage'));
    await tester.pumpAndSettle();
    expect(find.text('Coming up'), findsOneWidget);
  });
}
