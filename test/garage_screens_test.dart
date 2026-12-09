import 'dart:ui' show Size;

import 'package:car_vitals/app.dart';
import 'package:car_vitals/data/database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show BottomSheet, EditableText, Scrollable;

void main() {
  late AppDatabase db;

  /// Opens an in memory database (which seeds the catalog) and adds two cars:
  /// a Civic with records and an oil change due in 750 miles, and an F-150
  /// with nothing logged.
  Future<void> openDatabase(WidgetTester tester, {bool withCars = true}) async {
    await tester.runAsync(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await db.allMakes(); // forces the open and the catalog seed
      if (!withCars) return;
      final civic = await db.addVehicle(
        VehiclesCompanion.insert(
          nickname: '2022 Honda Civic Sport',
          customMake: const Value('Honda'),
          customModel: const Value('Civic'),
          year: 2022,
          currentMileage: const Value(48250),
          drivetrain: const Value('FWD'),
        ),
      );
      await db.addVehicle(
        VehiclesCompanion.insert(
          nickname: '2019 Ford F-150 XLT',
          customMake: const Value('Ford'),
          customModel: const Value('F-150'),
          year: 2019,
          currentMileage: const Value(87400),
        ),
      );
      await db.into(db.serviceRecords).insert(
            ServiceRecordsCompanion.insert(
              vehicleId: civic,
              type: 'Oil change',
              serviceDate: DateTime(DateTime.now().year, 3, 12),
              mileage: 45800,
              cost: const Value(74),
            ),
          );
      await db.into(db.reminders).insert(
            RemindersCompanion.insert(
              vehicleId: civic,
              serviceType: 'Oil change',
              dueMileage: const Value(49000),
            ),
          );
    });
  }

  Future<void> pumpApp(WidgetTester tester, {bool withCars = true}) async {
    // The mockup size: 390 by 844 logical pixels.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openDatabase(tester, withCars: withCars);
    await tester.pumpWidget(CarVitalsApp(db: db));
    await tester.pumpAndSettle();
  }

  tearDown(() async {
    await db.close();
  });

  testWidgets('An empty garage offers to add the first car', (tester) async {
    await pumpApp(tester, withCars: false);

    expect(find.text('Add your first car'), findsOneWidget);
    expect(find.text('No vehicles yet'), findsOneWidget);
    expect(find.text('Coming up'), findsNothing);
  });

  testWidgets('Home shows both cars from the database and Coming up',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('2 vehicles, 1 reminder'), findsOneWidget);
    expect(find.text('2022 Honda Civic Sport'), findsOneWidget);
    expect(find.text('48,250 mi'), findsOneWidget);
    expect(find.text('Oil change due in 750 mi'), findsOneWidget);
    expect(find.text('2019 Ford F-150 XLT'), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.text('Coming up'), findsOneWidget);
  });

  testWidgets('Tapping a car opens its detail and Back returns',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();

    expect(find.text('Back to garage'), findsOneWidget);
    expect(find.text('48,250'), findsOneWidget);
    expect(find.text('Oil change'), findsOneWidget);
    expect(find.text('Mar 12, 45,800 mi'), findsOneWidget);
    expect(find.text('Add service'), findsOneWidget);

    await tester.tap(find.text('Back to garage'));
    await tester.pumpAndSettle();
    expect(find.text('Back to garage'), findsNothing);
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

  testWidgets('The Details tab says where each value came from',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('Manual, you type the mileage'), findsOneWidget);
    expect(find.text('FWD'), findsOneWidget);
    expect(find.text('Entered by you'), findsWidgets);
  });

  testWidgets('Add a car from the catalog and it shows on Home',
      (tester) async {
    await pumpApp(tester, withCars: false);

    await tester.tap(find.text('Add car').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pick a make'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Honda'),
      100,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.text('Honda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Honda'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pick a model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Civic'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pick a trim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sport').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(EditableText).at(0), '2022');
    await tester.enterText(find.byType(EditableText).at(2), '48250');
    await tester.ensureVisible(find.text('Add car').last);
    await tester.tap(find.text('Add car').last);
    await tester.pumpAndSettle();

    expect(find.text('2022 Honda Civic Sport'), findsOneWidget);
    expect(find.text('48,250 mi'), findsOneWidget);
    expect(find.text('Add your first car'), findsNothing);
  });

  testWidgets('A car that is not in the catalog can be typed in',
      (tester) async {
    await pumpApp(tester, withCars: false);

    await tester.tap(find.text('Add car').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pick a make'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My car is not listed'));
    await tester.pumpAndSettle();

    // Make, model and trim are now typed fields, then year.
    await tester.enterText(find.byType(EditableText).at(0), 'Saab');
    await tester.enterText(find.byType(EditableText).at(1), '9-3');
    await tester.enterText(find.byType(EditableText).at(3), '2005');
    await tester.enterText(find.byType(EditableText).at(5), '120000');
    await tester.ensureVisible(find.text('Add car').last);
    await tester.tap(find.text('Add car').last);
    await tester.pumpAndSettle();

    expect(find.text('2005 Saab 9-3'), findsOneWidget);
    final saved = await tester.runAsync(() => db.select(db.vehicles).get());
    expect(saved!.single.customMake, 'Saab');
    expect(saved.single.makeId, isNull);
    expect(saved.single.trackingMode, 'manual');
  });

  testWidgets('Required fields are checked before saving', (tester) async {
    await pumpApp(tester, withCars: false);

    await tester.tap(find.text('Add car').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add car').last);
    await tester.tap(find.text('Add car').last);
    await tester.pumpAndSettle();

    expect(find.text('Pick a make, or choose My car is not listed'),
        findsOneWidget);
    expect(find.text('Enter the model year'), findsOneWidget);
    expect(find.text('Enter the mileage'), findsOneWidget);
    final saved = await tester.runAsync(() => db.select(db.vehicles).get());
    expect(saved, isEmpty);
  });

  testWidgets('Marking a car sold hides it, keeps history, and Restore brings it back',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sold or no longer own'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as sold'));
    await tester.pumpAndSettle();

    // Back on Home: one car left and a Sold cars row.
    expect(find.text('2022 Honda Civic Sport'), findsNothing);
    expect(find.text('1 vehicle, 0 reminders'), findsOneWidget);
    expect(find.text('Sold cars'), findsOneWidget);
    final records =
        await tester.runAsync(() => db.select(db.serviceRecords).get());
    expect(records, hasLength(1)); // history is kept

    await tester.tap(find.text('Sold cars'));
    await tester.pumpAndSettle();
    expect(find.text('2022 Honda Civic Sport'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to garage'));
    await tester.pumpAndSettle();
    expect(find.text('2022 Honda Civic Sport'), findsOneWidget);
    expect(find.text('Sold cars'), findsNothing);
  });

  testWidgets('Delete permanently asks first and removes the car and records',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();

    expect(find.text('Delete 2022 Honda Civic Sport?'), findsOneWidget);
    expect(find.textContaining('1 service record'), findsOneWidget);

    // Cancel keeps the car.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Back to garage'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete car and records'));
    await tester.pumpAndSettle();

    expect(find.text('2022 Honda Civic Sport'), findsNothing);
    final records =
        await tester.runAsync(() => db.select(db.serviceRecords).get());
    expect(records, isEmpty);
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
