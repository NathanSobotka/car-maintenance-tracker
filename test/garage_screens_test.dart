import 'dart:ui' show Size;

import 'package:car_vitals/app.dart';
import 'package:car_vitals/background.dart';
import 'package:car_vitals/data/database.dart';
import 'package:car_vitals/app_scope.dart';
import 'package:car_vitals/widgets_home/widgets_b.dart';
import 'package:car_vitals/data/receipt_storage.dart';
import 'package:car_vitals/features/garage/formatters.dart';
import 'package:car_vitals/logic/reminder_engine.dart';
import 'package:car_vitals/services/glovebox_lock.dart';
import 'package:car_vitals/notifications/reminder_notifier.dart';
import 'package:car_vitals/services/tracking.dart';
import 'package:car_vitals/ui/theme/app_theme.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:car_vitals/features/garage/garage_repository.dart';
import 'package:car_vitals/widgets_home/home_widgets.dart';
import 'package:car_vitals/widgets_home/widget_data.dart';
import 'package:car_vitals/widgets_home/widget_look.dart';
import 'fake_car_photos.dart';
import 'fake_home_widgets.dart';
import 'fake_tracking.dart';
import 'fake_web.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleState, BottomSheet, Brightness, Color, EditableText, Icons, Scrollable, Switch, Text, ThemeMode;

/// Stands in for the camera, gallery and the app's photo folder.
class FakeReceiptStorage implements ReceiptStorage {
  int _count = 0;
  final List<String> deleted = [];

  @override
  Future<String?> pickAndSave(ReceiptSource source) async =>
      '/fake/receipt_${++_count}.jpg';

  @override
  Future<void> deleteFiles(Iterable<String> paths) async =>
      deleted.addAll(paths);
}

/// Stands in for the phone's screen lock.
class FakeGloveboxLock extends GloveboxLock {
  bool lockSet = true;
  bool pass = true;
  int prompts = 0;
  bool secure = false;

  @override
  Future<bool> available() async => lockSet;

  @override
  Future<bool> unlock() async {
    prompts++;
    return pass;
  }

  @override
  Future<void> setSecure(bool on) async => secure = on;
}

/// Stands in for Android notifications: records what would be scheduled.
class FakeNotifier implements ReminderNotifier {
  void Function(String payload)? onTap;
  bool enabled = true;
  int permissionRequests = 0;
  final List<List<PlannedNotification>> plans = [];
  final List<Duration> tests = [];

  List<PlannedNotification> get lastPlan => plans.isEmpty ? const [] : plans.last;

  @override
  Future<String?> init({required void Function(String payload) onTap}) async {
    this.onTap = onTap;
    return null;
  }

  final List<({int id, String title, String body, String payload})> recallAlerts = [];

  @override
  Future<void> showRecallAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    recallAlerts.add((id: id, title: title, body: body, payload: payload));
  }

  final List<({int id, String title, String body, String payload})> serviceAlerts = [];

  @override
  Future<void> showServiceAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    serviceAlerts.add((id: id, title: title, body: body, payload: payload));
  }

  @override
  Future<bool> areEnabled() async => enabled;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return enabled;
  }

  @override
  Future<void> apply(List<PlannedNotification> plan) async => plans.add(plan);

  @override
  Future<void> scheduleTest(Duration delay) async => tests.add(delay);
}

void main() {
  late AppDatabase db;
  late FakeReceiptStorage storage;
  late FakeNotifier notifier;
  late FakeWeb web;
  late FakeTracking tracking;
  late FakeCarPhotos carPhotos;
  late FakeHomeWidgetBridge widgets;
  late FakeWidgetPainter painter;
  late FakePermissions permissions;
  late FakeGloveboxLock lock;
  late FakeReceiptStorage papers;

  // The Civic's last oil change, 30 days ago, so nothing depends on today's
  // date.
  final today = DateTime.now();
  final oilDate = DateTime(today.year, today.month, today.day - 30);

  /// Opens an in memory database (which seeds the catalog) and adds two cars,
  /// each with the starting schedule: a Civic with an oil change logged and a
  /// tire rotation reminder due in 350 miles, and an F-150 with nothing logged.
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
              serviceDate: oilDate,
              mileage: 45800,
              cost: const Value(74),
            ),
          );
      await db.into(db.reminders).insert(
            RemindersCompanion.insert(
              vehicleId: civic,
              serviceType: 'Tire rotation',
              dueMileage: const Value(48600),
            ),
          );
    });
  }

  /// Drags the slide to confirm thumb all the way across.
  Future<void> slideToDelete(WidgetTester tester) async {
    await tester.drag(find.byIcon(Icons.arrow_forward), const Offset(600, 0));
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    bool withCars = true,
    void Function(FakeWeb web)? configureWeb,
    void Function(FakeTracking tracking)? configureTracking,
    void Function(FakeCarPhotos photos)? configurePhotos,
    void Function(FakeHomeWidgetBridge widgets)? configureWidgets,
    void Function(FakeGloveboxLock lock)? configureLock,
  }) async {
    // The mockup size: 390 by 844 logical pixels.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openDatabase(tester, withCars: withCars);
    storage = FakeReceiptStorage();
    notifier = FakeNotifier();
    web = FakeWeb();
    configureWeb?.call(web);
    tracking = FakeTracking();
    configureTracking?.call(tracking);
    permissions = FakePermissions();
    carPhotos = FakeCarPhotos();
    configurePhotos?.call(carPhotos);
    widgets = FakeHomeWidgetBridge();
    configureWidgets?.call(widgets);
    painter = FakeWidgetPainter();
    lock = FakeGloveboxLock();
    configureLock?.call(lock);
    papers = FakeReceiptStorage();
    await tester.pumpWidget(
      CarVitalsApp(
        db: db,
        receipts: storage,
        gloveboxStorage: papers,
        gloveboxLock: lock,
        carPhotos: carPhotos,
        notifier: notifier,
        lookups: web.lookupsFor(db),
        tracking: tracking,
        trackingPermissions: permissions,
        homeWidgetBridge: widgets,
        widgetPainter: painter,
      ),
    );
    await tester.pumpAndSettle();
    // Let the notification resync's debounce run.
    await tester.pump(ReminderScheduler.debounce);
    await tester.pumpAndSettle();
  }

  tearDown(() async {
    // The palette is global, so a dark test must not leak into the next.
    AppColors.use(AppPalette.light);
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

    expect(find.text('2 vehicles, 2 reminders'), findsOneWidget);
    expect(find.text('2022 Honda Civic Sport'), findsOneWidget);
    expect(find.text('48,250 mi'), findsOneWidget);
    expect(find.text('Tire rotation due in 350 mi'), findsOneWidget);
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
    expect(find.text('${formatDate(oilDate)}, 45,800 mi'), findsOneWidget);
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
    // Typed mileage shows the day it was typed, not an estimate.
    expect(find.textContaining('48,250 mi, updated'), findsOneWidget);
    expect(find.text('Add your first car'), findsNothing);
    final readings = await tester.runAsync(() => db.select(db.mileageReadings).get());
    expect(readings!.single.mileage, 48250);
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

    // Released early, the thumb springs back and nothing is deleted.
    await tester.drag(find.byIcon(Icons.arrow_forward), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete 2022 Honda Civic Sport?'), findsOneWidget);
    expect(
      await tester.runAsync(() => db.vehicleById(1)),
      isNotNull,
    );

    // Cancel keeps the car.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Back to garage'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();
    await slideToDelete(tester);
    await tester.pumpAndSettle();

    expect(find.text('2022 Honda Civic Sport'), findsNothing);
    final records =
        await tester.runAsync(() => db.select(db.serviceRecords).get());
    expect(records, isEmpty);
  });

  testWidgets('Bottom bar switches tabs', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Glovebox'));
    await tester.pumpAndSettle();
    expect(find.text('Add a paper'), findsOneWidget);

    await tester.tap(find.text('Garage'));
    await tester.pumpAndSettle();
    expect(find.text('Coming up'), findsOneWidget);
  });
  testWidgets('The Glovebox stays locked until the screen lock is passed', (tester) async {
    await pumpApp(tester, configureLock: (l) => l.pass = false);
    expect(lock.prompts, 0);

    await tester.tap(find.text('Glovebox'));
    await tester.pumpAndSettle();
    expect(lock.prompts, 1);
    expect(find.text('Add a paper'), findsNothing);

    lock.pass = true;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('Add a paper'), findsOneWidget);
    expect(lock.secure, isTrue);

    // Leaving the tab locks it, and coming back asks again.
    await tester.tap(find.text('Garage'));
    await tester.pumpAndSettle();
    expect(lock.secure, isFalse);
    await tester.tap(find.text('Glovebox'));
    await tester.pumpAndSettle();
    expect(lock.prompts, 3);
  });

  testWidgets('A phone without a screen lock cannot open the Glovebox', (tester) async {
    await pumpApp(tester, configureLock: (l) => l.lockSet = false);
    await tester.tap(find.text('Glovebox'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Set a screen lock'), findsOneWidget);
    expect(find.text('Add a paper'), findsNothing);
  });

  testWidgets('A paper is saved with its photo and listed under the car', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Glovebox'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a paper'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registration'));
    await tester.ensureVisible(find.text('Upload from gallery'));
    await tester.tap(find.text('Upload from gallery'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final items = await tester.runAsync(db.allGloveboxItems);
    expect(items!.single.title, 'Registration');
    expect(items.single.vehicleId, isNotNull);
    expect(items.single.filePath, '/fake/receipt_1.jpg');
    expect(find.text('Registration'), findsOneWidget);
    expect(papers.deleted, isEmpty);
  });

  testWidgets('Update mileage saves a reading and checks for a lower number',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Miles'));
    await tester.pumpAndSettle();

    // Lower than the current 48,250: refused.
    await tester.enterText(find.byType(EditableText), '40000');
    await tester.tap(find.text('Save mileage'));
    await tester.pumpAndSettle();
    expect(find.textContaining('lower than 48,250 mi'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), '49000');
    await tester.tap(find.text('Save mileage'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Back to garage'));
    await tester.pumpAndSettle();
    expect(find.textContaining('49,000 mi, updated'), findsOneWidget);
    final readings =
        await tester.runAsync(() => db.select(db.mileageReadings).get());
    expect(readings!.map((r) => r.mileage), [49000]);
    expect((await tester.runAsync(() => db.vehicleById(1)))!.currentMileage,
        49000);
  });

  testWidgets('Quick log saves a service in one tap, and Undo removes it',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tire rotation'));
    await tester.pumpAndSettle();

    var records = await tester.runAsync(() => db.select(db.serviceRecords).get());
    expect(records!.map((r) => r.type), contains('Tire rotation'));
    final quick = records.firstWhere((r) => r.type == 'Tire rotation');
    expect(quick.mileage, 48250);
    expect(find.text('Logged Tire rotation at 48,250 mi.'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    records = await tester.runAsync(() => db.select(db.serviceRecords).get());
    expect(records!.map((r) => r.type), isNot(contains('Tire rotation')));
  });

  testWidgets('Log a service with a receipt and see it in the history',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2019 Ford F-150 XLT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pick a service'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cabin air filter').last);
    await tester.pumpAndSettle();

    // Mileage is first, then cost.
    await tester.enterText(find.byType(EditableText).at(0), '88000');
    await tester.enterText(find.byType(EditableText).at(1), '28.50');

    await tester.ensureVisible(find.text('Add receipt'));
    await tester.tap(find.text('Add receipt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Remove photo'), findsOneWidget);

    await tester.ensureVisible(find.text('Save service'));
    await tester.tap(find.text('Save service'));
    await tester.pumpAndSettle();

    // Back on the detail screen: the record, the new mileage and the count.
    expect(find.text('Cabin air filter'), findsOneWidget);
    expect(find.text(r'$28.50'), findsWidgets);
    expect(find.text('88,000'), findsOneWidget);
    final photos = await tester.runAsync(() => db.select(db.receiptPhotos).get());
    expect(photos, hasLength(1));

    // Open the record: the receipt is there, and deleting the record deletes
    // the photo file too.
    await tester.tap(find.text('Cabin air filter'));
    await tester.pumpAndSettle();
    expect(find.text('Receipts'), findsOneWidget);
    expect(find.bySemanticsLabel('Receipt photo'), findsOneWidget);

    await tester.tap(find.text('Delete record'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete record').last);
    await tester.pumpAndSettle();
    expect(storage.deleted, ['/fake/receipt_1.jpg']);
    expect(
      find.text('No service records yet. Tap Add service to log the first one.'),
      findsOneWidget,
    );
  });

  testWidgets('The service form checks the service and mileage',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('2019 Ford F-150 XLT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(EditableText).at(0), '');
    await tester.ensureVisible(find.text('Save service'));
    await tester.tap(find.text('Save service'));
    await tester.pumpAndSettle();

    expect(find.text('Pick a service'), findsWidgets);
    expect(find.text('Enter the mileage'), findsOneWidget);
    final records = await tester.runAsync(() => db.select(db.serviceRecords).get());
    expect(records!.where((r) => r.vehicleId == 2), isEmpty);
  });

  testWidgets('Deleting a car also deletes its receipt photo files',
      (tester) async {
    await pumpApp(tester);
    await tester.runAsync(() async {
      final id = await db.addServiceRecord(
        vehicleId: 1,
        type: 'Brakes',
        serviceDate: DateTime.now(),
        mileage: 48000,
        photoPaths: ['/fake/old_1.jpg', '/fake/old_2.jpg'],
      );
      expect(id, greaterThan(0));
    });
    await tester.pumpAndSettle();

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();
    await slideToDelete(tester);
    await tester.pumpAndSettle();

    expect(storage.deleted, containsAll(['/fake/old_1.jpg', '/fake/old_2.jpg']));
  });
  testWidgets('Home and the Reminders tab show the schedule', (tester) async {
    await pumpApp(tester);

    // The logged oil change is on the schedule: 50,800 is 2,550 miles away.
    expect(find.text('2,550 mi'), findsOneWidget);

    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();

    expect(find.text('Pick a car to see and change its reminders.'),
        findsOneWidget);
    expect(find.text('2 reminders, 8 not logged yet'), findsOneWidget);
    expect(find.text('0 reminders, 9 not logged yet'), findsOneWidget);

    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();
    expect(find.text('Back to reminders'), findsOneWidget);
    expect(
      find.text('Every 5,000 mi or 6 months. '
          'Last done ${formatDate(oilDate)} at 45,800 mi'),
      findsOneWidget,
    );
    // Services never logged say so, and get no due point.
    expect(find.text('Not logged'), findsWidgets);
  });

  testWidgets('Editing an interval previews the change and saves it',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Oil change').first);
    await tester.pumpAndSettle();
    expect(find.text("Starting value, check your owner's manual."),
        findsOneWidget);

    await tester.enterText(find.byType(EditableText).at(0), '7000');
    await tester.pump();
    expect(find.text('Next Oil change moves from 50,800 mi to 52,800 mi.'),
        findsOneWidget);
    expect(find.text("Starting value, check your owner's manual."),
        findsNothing);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final intervals =
        await tester.runAsync(() => db.select(db.maintenanceIntervals).get());
    final oil = intervals!
        .firstWhere((i) => i.vehicleId == 1 && i.serviceType == 'Oil change');
    expect(oil.intervalMiles, 7000);
    expect(oil.intervalMonths, 6);
    expect(find.text('4,550 mi'), findsOneWidget);
  });

  testWidgets('A reminder for tomorrow is scheduled for 9:00 tomorrow',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add reminder').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick a service'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brake fluid').last); // the picker, not the row behind it
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick a date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // the picker opens on tomorrow
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save reminder'));
    await tester.pumpAndSettle();
    await tester.pump(ReminderScheduler.debounce);
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final tomorrowAtNine = DateTime(now.year, now.month, now.day + 1, 9);
    final planned = notifier.lastPlan.where((n) => n.title == 'Brake fluid due today');
    expect(planned.map((n) => n.at), [tomorrowAtNine]);
    expect(planned.single.payload, 'vehicle:1');
  });

  testWidgets('Mark done ends a one time reminder', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2022 Honda Civic Sport'));
    await tester.pumpAndSettle();

    // The Civic's own reminder is due soon, so it is the first row.
    await tester.tap(find.text('Tire rotation').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark done'));
    await tester.pumpAndSettle();

    final reminders = await tester.runAsync(() => db.select(db.reminders).get());
    expect(reminders!.single.completed, isTrue);

    // The Undo snackbar floats above the bottom bar, so the tabs still work.
    expect(find.text('Tire rotation marked done.'), findsOneWidget);
    await tester.tap(find.text('Garage'));
    await tester.pumpAndSettle();
    expect(find.text('2 vehicles, 1 reminder'), findsOneWidget);

    // Undo brings the reminder back.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final again = await tester.runAsync(() => db.select(db.reminders).get());
    expect(again!.single.completed, isFalse);
    expect(find.text('2 vehicles, 2 reminders'), findsOneWidget);
  });

  testWidgets('Settings turns the nudge off and sends a test notification',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('On. You get a heads up before a service is due.'),
        findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => db.setting('nudge_enabled')), 'false');

    await tester.tap(find.text('Send a test notification'));
    await tester.pumpAndSettle();
    expect(notifier.tests, [const Duration(minutes: 1)]);
  });

  testWidgets('Tapping a mileage notification opens the Update mileage sheet',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    notifier.onTap!('updateMileage:1');
    await tester.pumpAndSettle();

    expect(find.text('Back to garage'), findsOneWidget);
    expect(find.text('2022 Honda Civic Sport'), findsWidgets);
    expect(find.text('Save mileage'), findsOneWidget);
  });
  group('Specs and recalls', () {
    const vin = '1HGCM82633A004352';

    void oneRecall(FakeWeb w) =>
        w.recalls = [recallRowFor('22V111000', '03/05/2022', component: 'FUEL SYSTEM')];

    Future<void> openDetails(WidgetTester tester) async {
      await tester.tap(find.text('2022 Honda Civic Sport'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
    }

    Future<void> giveCivicAVin(WidgetTester tester) => tester.runAsync(
          () => db.updateVehicle(1, const VehiclesCompanion(vin: Value(vin))),
        );

    Future<void> tapVisible(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('opening the app checks recalls, notifies and badges the cards',
        (tester) async {
      await pumpApp(tester, configureWeb: oneRecall);
      expect(web.requests.where((u) => u.path == '/recalls/recallsByVehicle'),
          hasLength(2));
      expect(notifier.recallAlerts.map((a) => a.title),
          unorderedEquals(['New recall for your Civic', 'New recall for your F-150']));
      expect(notifier.recallAlerts.first.payload, startsWith('recalls:'));
      expect(find.text('1 open recall'), findsNWidgets(2));
    });

    testWidgets('a second open within a day does not ask or notify again',
        (tester) async {
      await pumpApp(tester, configureWeb: oneRecall);
      final asked = web.requests.length;
      final alerts = notifier.recallAlerts.length;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(web.requests.length, asked);
      expect(notifier.recallAlerts.length, alerts);
    });

    testWidgets('tapping a recall notification opens that car\'s recalls',
        (tester) async {
      await pumpApp(tester, configureWeb: oneRecall);
      notifier.onTap!('recalls:1');
      await tester.pumpAndSettle();
      expect(find.text('Back to Civic'), findsOneWidget);
      expect(find.text('Fuel system'), findsOneWidget);
    });

    testWidgets('the recall list explains, and a recall can be marked fixed',
        (tester) async {
      await pumpApp(tester, configureWeb: oneRecall);
      await openDetails(tester);
      await tester.tap(find.text('1 open recall'));
      await tester.pumpAndSettle();

      expect(find.text('Fuel system'), findsOneWidget);
      expect(find.text('Consequence of 22V111000'), findsOneWidget);
      expect(find.text('Remedy for 22V111000'), findsOneWidget);
      expect(find.textContaining('A repair may already be done'), findsOneWidget);
      expect(find.textContaining('Last checked'), findsOneWidget);
      // Looking at the list counts as seeing it.
      final seen = await tester.runAsync(() => db.allRecalls());
      expect(seen!.where((r) => r.vehicleId == 1).single.status, 'seen');

      await tester.tap(find.text('Mark fixed'));
      await tester.pumpAndSettle();
      expect(find.text('No open recalls.'), findsOneWidget);
      expect(find.text('Fixed or dismissed'), findsOneWidget);
      expect(find.text('Reopen'), findsOneWidget);

      // A fixed recall stays fixed after the next check.
      await tester.tap(find.text('Check now'));
      await tester.pumpAndSettle();
      expect(find.text('No open recalls.'), findsOneWidget);
    });

    testWidgets('offline keeps the last list and says why', (tester) async {
      await pumpApp(tester, configureWeb: (w) => w.status = 500);
      expect(notifier.recallAlerts, isEmpty);
      expect(find.text('1 open recall'), findsNothing);
      await openDetails(tester);
      expect(find.text('Not checked yet'), findsOneWidget);
      await tester.tap(find.text('Not checked yet'));
      await tester.pumpAndSettle();
      expect(find.text('Not checked yet.'), findsOneWidget);
      await tester.tap(find.text('Check now'));
      await tester.pumpAndSettle();
      expect(find.textContaining('500'), findsOneWidget);
      expect(find.textContaining('Showing the last list'), findsOneWidget);
    });

    testWidgets('the VIN link opens the NHTSA page for that VIN', (tester) async {
      await pumpApp(tester, configureWeb: oneRecall);
      await giveCivicAVin(tester);
      await openDetails(tester);
      await tester.tap(find.text('1 open recall'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check my VIN on NHTSA'));
      await tester.pumpAndSettle();
      expect(web.opened.single.toString(), 'https://www.nhtsa.gov/recalls?vin=$vin');
    });

    testWidgets('Fill from VIN fills specs and marks each From VIN',
        (tester) async {
      await pumpApp(tester, configureWeb: (w) {
        w.vinRow = vinRowFor(make: 'HONDA', model: 'Civic', year: '2022');
      });
      await giveCivicAVin(tester);
      await openDetails(tester);
      expect(find.text('Not set, tap to add'), findsWidgets);

      await tapVisible(tester, find.text('Fill from VIN'));
      expect(find.text('Filled 7 from the VIN.'), findsOneWidget);
      await tester.ensureVisible(find.text('2.5 L'));
      expect(find.text('2.5 L'), findsOneWidget);
      expect(find.text('From VIN'), findsNWidgets(7));
    });

    testWidgets('a VIN for another car fills nothing', (tester) async {
      await pumpApp(tester, configureWeb: (w) {
        w.vinRow = vinRowFor(make: 'MAZDA', model: 'Mazda3', year: '2014');
      });
      await giveCivicAVin(tester);
      await openDetails(tester);
      await tapVisible(tester, find.text('Fill from VIN'));
      expect(find.textContaining('This VIN is for a 2014 MAZDA Mazda3'), findsOneWidget);
      expect(find.textContaining('Nothing was filled in'), findsOneWidget);
      expect(find.text('From VIN'), findsNothing);
    });

    testWidgets('Fill from VIN asks for a VIN when there is none',
        (tester) async {
      await pumpApp(tester);
      await openDetails(tester);
      await tapVisible(tester, find.text('Fill from VIN'));
      expect(find.textContaining('Add the VIN first'), findsOneWidget);
      expect(web.requests.where((u) => u.host == 'vpic.nhtsa.dot.gov'), isEmpty);
    });

    testWidgets('the EPA fills fuel economy after you choose which one',
        (tester) async {
      await pumpApp(tester, configureWeb: (w) {
        w.epaOptions = {
          'Civic': [('111', 'Auto (variable gear ratios), 4 cyl, 2.0 L')],
        };
        w.epaVehicles = {
          '111': {'city08': '30', 'highway08': '38', 'comb08': '33', 'drive': 'Front-Wheel Drive'},
        };
      });
      await openDetails(tester);
      await tapVisible(tester, find.text('Fuel economy (EPA)'));
      expect(find.text('Which one is yours?'), findsOneWidget);
      await tester.tap(find.text('Civic, Auto (variable gear ratios), 4 cyl, 2.0 L'));
      await tester.pumpAndSettle();
      expect(find.text('Filled 3 fuel economy numbers from the EPA.'), findsOneWidget);
      await tester.ensureVisible(find.text('33 mpg'));
      expect(find.text('33 mpg'), findsOneWidget);
      expect(find.text('From EPA'), findsNWidgets(3));
    });

    testWidgets('a car the EPA does not list says so', (tester) async {
      await pumpApp(tester);
      await openDetails(tester);
      await tapVisible(tester, find.text('Fuel economy (EPA)'));
      expect(find.textContaining('The EPA does not list a 2022 Honda Civic'), findsOneWidget);
    });

    testWidgets('you can type a spec, tick it checked, and remove it',
        (tester) async {
      await pumpApp(tester);
      await openDetails(tester);
      await tapVisible(tester, find.text('Oil type'));
      await tester.enterText(find.byType(EditableText).first, '0W-20 synthetic');
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('0W-20 synthetic'));
      expect(find.text('0W-20 synthetic'), findsOneWidget);
      expect(find.text('You added it, checked'), findsOneWidget);

      await tapVisible(tester, find.text('0W-20 synthetic'));
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('0W-20 synthetic'), findsNothing);
    });

    testWidgets('typing over a looked up value makes it yours', (tester) async {
      await pumpApp(tester, configureWeb: (w) {
        w.vinRow = vinRowFor(make: 'HONDA', model: 'Civic', year: '2022');
      });
      await giveCivicAVin(tester);
      await openDetails(tester);
      await tapVisible(tester, find.text('Fill from VIN'));
      await tapVisible(tester, find.text('2.5 L'));
      await tester.enterText(find.byType(EditableText).first, '2.0 L');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('2.0 L'));
      expect(find.text('2.0 L'), findsOneWidget);
      expect(find.text('From VIN'), findsNWidgets(6));

      // A later lookup does not take it back.
      await tapVisible(tester, find.text('Fill from VIN'));
      expect(find.text('Filled 0 from the VIN. Kept 1 you typed.'), findsNothing);
      await tester.ensureVisible(find.text('2.0 L'));
      expect(find.text('2.0 L'), findsOneWidget);
    });
  });

  group('Trip tracking', () {
    Future<void> tapVisible(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    // Links the Civic, with its typed 48,250 read yesterday, so drives since
    // count toward the estimate.
    Future<void> linkCivic(WidgetTester tester) => tester.runAsync(() async {
          await db.into(db.mileageReadings).insert(MileageReadingsCompanion.insert(
            vehicleId: 1,
            mileage: 48250,
            readAt: DateTime.now().subtract(const Duration(days: 1)),
          ));
          await db.setTracking(1, trackingMode: 'bluetooth', bluetoothName: 'NissanConnect', bluetoothAddress: 'AA:BB:CC:00:11:22');
        });

    testWidgets('setting up a car asks for each permission, links the device and turns tracking on',
        (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      // The section after it, so the car rows are built.
      await tester.scrollUntilVisible(
        find.text('Your widgets'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Manual, you type the mileage').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manual, you type the mileage').first);
      await tester.pumpAndSettle();

      expect(find.text('Turn on'), findsNWidgets(4));
      for (var i = 0; i < 4; i++) {
        final next = find.text('Turn on').first;
        await tester.ensureVisible(next);
        await tester.pumpAndSettle();
        await tester.tap(next);
        await tester.pumpAndSettle();
      }
      expect(find.text('Turn on'), findsNothing);
      expect(permissions.asked, TrackingNeed.values);

      await tester.ensureVisible(find.text('NissanConnect'));
      await tester.tap(find.text('NissanConnect'));
      await tester.pumpAndSettle();
      final toggle = find.byType(Switch).last;
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      final car = await tester.runAsync(() => db.vehicleById(1));
      expect(car!.trackingMode, 'bluetooth');
      expect(car.bluetoothAddress, 'AA:BB:CC:00:11:22');
      expect(tracking.links.single.vehicleId, 1);
      expect(tracking.links.single.name, 'Civic');
    });

    testWidgets('a sold or manual car is never linked', (tester) async {
      await pumpApp(tester);
      await tester.runAsync(() => db.setTracking(2, trackingMode: 'manual', bluetoothName: 'X', bluetoothAddress: 'AA:00'));
      await tester.pumpAndSettle();
      await linkCivic(tester);
      await tester.pumpAndSettle();
      expect(tracking.links.map((l) => l.vehicleId), [1]);
    });

    testWidgets('finished drives raise the estimate, shown as est.', (tester) async {
      await pumpApp(tester);
      await linkCivic(tester);
      final now = DateTime.now();
      tracking.addTrip('t1', 1, now.subtract(const Duration(hours: 2)), now.subtract(const Duration(hours: 1)), 160934.4);
      tracking.addParking('p1', 1, 40.0, -75.0, 9, now.subtract(const Duration(hours: 1)));
      tracking.announce();
      await tester.pumpAndSettle();

      // 48,250 typed + 100 GPS miles.
      expect(find.text('48,350 mi est.'), findsOneWidget);
      expect(find.text('Parked 1 h ago'), findsOneWidget);
      expect(tracking.queue, isEmpty);
    });

    testWidgets('a drive ending with the app closed saves the trip and redraws the widgets',
        (tester) async {
      await openDatabase(tester);
      await linkCivic(tester);
      final t = FakeTracking();
      final w = FakeHomeWidgetBridge()..placed = [PlacedWidget(id: 41, size: '2x2')];
      final p = FakeWidgetPainter();
      final n = FakeNotifier();
      final now = DateTime.now();
      t.addTrip('t1', 1, now.subtract(const Duration(minutes: 40)), now.subtract(const Duration(minutes: 5)), 160934.4);

      await tester.runAsync(() => runBackgroundRefresh(
            db: db,
            tracking: t,
            bridge: w,
            painter: p,
            notifier: n,
            closeDatabase: false,
          ));

      expect(t.queue, isEmpty, reason: 'the trip is acknowledged');
      final trips = await tester.runAsync(() => db.select(db.trips).get());
      expect(trips!.single.eventId, 't1');
      expect(p.painted.single.$1, 41);
      expect(w.shown[41]?['path'], '/fake/41.png');
      expect(n.plans, isNotEmpty, reason: 'reminders are rescheduled from the new mileage');
      await tester.runAsync(db.close);
    });

    testWidgets('widgets count down from the trip estimate, marked ~', (tester) async {
      await pumpApp(tester);
      await linkCivic(tester);
      final now = DateTime.now();
      tracking.addTrip('t1', 1, now.subtract(const Duration(hours: 2)), now.subtract(const Duration(hours: 1)), 160934.4);
      tracking.announce();
      await tester.pumpAndSettle();

      final data = await tester.runAsync(() => GarageRepository(db).load());
      final civic = WidgetData.from(data!.vehicles.firstWhere((v) => v.row.id == 1));
      // The closest reminder counts from the estimate: 100 GPS miles fewer
      // than from the typed 48,250.
      final typedLeft = civic.first!.item!.milesLeft!;
      expect(civic.firstMilesLeft, typedLeft - 100);
      expect(civic.firstMilesEstimated, isTrue);
      expect(civic.firstShort, '~${formatMiles(typedLeft - 100)}');
    });

    testWidgets('a drive in progress shows Driving now', (tester) async {
      await pumpApp(tester, configureTracking: (t) {
        t.active = ActiveTrip(vehicleId: 1, startedAt: DateTime.now(), miles: 2, isTest: false);
      });
      await linkCivic(tester);
      await tester.pumpAndSettle();
      expect(find.text('Driving now'), findsOneWidget);
    });

    testWidgets('trips list shows calibrated miles and a deleted trip can come back',
        (tester) async {
      await pumpApp(tester);
      await linkCivic(tester);
      final start = DateTime.now().subtract(const Duration(hours: 3));
      tracking.addTrip('t1', 1, start, start.add(const Duration(minutes: 25)), 20921.5);
      tracking.addTrip('t2', 1, start, start.add(const Duration(minutes: 5)), 1609.344, test: true);
      tracking.announce();
      await tester.pumpAndSettle();

      await tester.tap(find.text('2022 Honda Civic Sport'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Not calibrated yet. Type your odometer now and then.'), findsOneWidget);
      await tapVisible(tester, find.text('2 recorded'));
      await tester.pumpAndSettle();

      expect(find.text('13.0 mi'), findsOneWidget);
      expect(find.text('Test trip, not counted. 5 min'), findsOneWidget);

      await tester.drag(find.text('13.0 mi'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('13.0 mi'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('13.0 mi'), findsOneWidget);
    });

    testWidgets('the parking screen without a Maps key shows the facts and opens Maps',
        (tester) async {
      await pumpApp(tester, configureTracking: (t) => t.here = (lat: 40.001, lon: -75.0));
      await linkCivic(tester);
      tracking.addParking('p1', 1, 40.0, -75.0, 45, DateTime.now().subtract(const Duration(minutes: 20)));
      tracking.announce();
      await tester.pumpAndSettle();
      await tester.tap(find.text('2022 Honda Civic Sport'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Parked 20 min ago'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Weak GPS signal'), findsOneWidget);
      expect(find.text('350 ft away'), findsOneWidget);
      await tester.tap(find.text('Directions'));
      await tester.pumpAndSettle();
      expect(web.opened.single.toString(), 'google.navigation:q=40.0,-75.0&mode=w');
      await tester.tap(find.text('Open in Maps'));
      await tester.pumpAndSettle();
      expect(web.opened.last.host, 'www.google.com');
    });
  });

  group('Car photo', () {
    Future<void> openPhoto(WidgetTester tester) async {
      await tester.tap(find.text('2022 Honda Civic Sport'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('None yet, tap to add'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('None yet, tap to add'));
      await tester.pumpAndSettle();
    }

    testWidgets('picks, crops, cuts out, and saves three copies', (tester) async {
      await pumpApp(tester);
      await openPhoto(tester);
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Background removed. Check the edges, then save.'), findsOneWidget);
      await tester.tap(find.text('Save photo'));
      await tester.pumpAndSettle();

      expect(carPhotos.events, ['pick gallery', 'crop', 'cutout', 'shrink 600']);
      final v = (await tester.runAsync(() => db.vehicleById(1)))!;
      expect(v.photoOriginalPath, endsWith('_original.jpg'));
      expect(v.photoCutoutPath, endsWith('_cutout.png'));
      expect(v.photoWidgetPath, endsWith('_widget.png'));
    });

    testWidgets('a failed cutout offers the whole photo instead', (tester) async {
      await pumpApp(tester, configurePhotos: (p) => p.cutoutError = 'No car found in that photo.');
      await openPhoto(tester);
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();
      expect(find.text('No car found in that photo.'), findsOneWidget);
      expect(find.text('Use without cutout'), findsNothing);
      await tester.tap(find.text('Save photo'));
      await tester.pumpAndSettle();
      final v = (await tester.runAsync(() => db.vehicleById(1)))!;
      expect(v.photoCutoutPath, isNull);
      expect(v.photoWidgetPath, isNotNull);
    });

    testWidgets('use without cutout keeps only the photo', (tester) async {
      await pumpApp(tester);
      await openPhoto(tester);
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use without cutout'));
      await tester.pumpAndSettle();
      expect(find.text('The whole photo will be used, in a rounded rectangle.'), findsOneWidget);
      await tester.tap(find.text('Save photo'));
      await tester.pumpAndSettle();
      expect((await tester.runAsync(() => db.vehicleById(1)))!.photoCutoutPath, isNull);
    });

    testWidgets('a see through PNG skips the cutout', (tester) async {
      await pumpApp(tester, configurePhotos: (p) => p.alreadyCut = true);
      await openPhoto(tester);
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      expect(carPhotos.events, isNot(contains('cutout')));
      expect(find.text('Background removed. Check the edges, then save.'), findsOneWidget);
    });

    testWidgets('backing out of the picker changes nothing', (tester) async {
      await pumpApp(tester, configurePhotos: (p) => p.picked = null);
      await openPhoto(tester);
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Choose from gallery'), findsOneWidget);
      expect((await tester.runAsync(() => db.vehicleById(1)))!.photoWidgetPath, isNull);
    });

    testWidgets('replacing and removing delete the old files', (tester) async {
      await pumpApp(tester);
      await tester.runAsync(() => db.setCarPhoto(1, original: '/old/o.jpg', cutout: '/old/c.png', widget: '/old/w.png'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2022 Honda Civic Sport'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Background removed'));
      await tester.tap(find.text('Background removed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      expect(carPhotos.deleted, ['/old/o.jpg', '/old/c.png', '/old/w.png']);
      expect((await tester.runAsync(() => db.vehicleById(1)))!.photoOriginalPath, isNull);
    });
  });

  group('Home screen widgets', () {
    Future<void> openWidgets(WidgetTester tester) async {
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Your widgets'), 150, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Your widgets'));
      await tester.pumpAndSettle();
    }

    testWidgets('a new widget can be designed in every style and added', (tester) async {
      await pumpApp(tester);
      await openWidgets(tester);
      expect(find.text('No CarVitals widgets on your home screen yet.'), findsOneWidget);
      await tester.tap(find.text('Design a new widget'));
      await tester.pumpAndSettle();
      expect(find.text('New widget'), findsOneWidget);
      for (final style in ['Opaque', 'Translucent', 'Frosted', 'Liquid glass', 'Clear']) {
        await tester.scrollUntilVisible(find.text(style), 150, scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text(style));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: style);
      }
      // Opacity only shows for the see through styles.
      await tester.scrollUntilVisible(find.text('Opaque'), -150, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Opaque'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Opacity'), findsNothing);
      await tester.tap(find.text('Liquid glass'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Opacity 18%'), 150, scrollable: find.byType(Scrollable).first);
      expect(find.text('Opacity 18%'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Add to home screen'), -150, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Add to home screen'));
      await tester.pumpAndSettle();
      expect(widgets.pins.single.$1, '4x2');
      expect(find.textContaining('Pick where it goes'), findsOneWidget);

      // The launcher places it: the pending design is given to the new id.
      widgets.placed = [PlacedWidget(id: 41, size: '4x2', token: widgets.pins.single.$2)];
      widgets.fireChanged();
      await tester.pumpAndSettle();
      final saved = HomeWidgetConfig.fromJson((await db.setting('widget:41'))!)!;
      expect(saved.kind, 'health');
      expect(saved.style, WidgetCardStyle.liquid);
      expect(widgets.shown[41]?['tap'], startsWith('vehicle:'));
      expect(painter.painted.last.$2, const Size(350, 170));
    });

    testWidgets('the Parked map widget draws the real map around the spot', (tester) async {
      await pumpApp(tester, configureWidgets: (w) {
        w.placed = [PlacedWidget(id: 41, size: '4x2')];
        w.map = '/maps/spot.png';
      });
      await tester.pumpAndSettle();
      await tester.runAsync(() => db.importTracking(newTrips: const [], newParking: [
            ParkedLocationsCompanion.insert(
              vehicleId: 1,
              eventId: 'p1',
              latitude: 41.5,
              longitude: -81.7,
              parkedAt: DateTime.now(),
            ),
          ]));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final service = AppScope.of(tester.element(find.text('Garage').first)).homeWidgets;
      await tester.runAsync(() => service.save(41, const HomeWidgetConfig(kind: 'parked', vehicleId: 1)));
      await tester.pumpAndSettle();

      // Asked at the widget's drawn size (350 by 170 at 2.75 pixels each).
      expect(widgets.mapCalls.last, (41.5, -81.7, 963, 468));
      final drawn = painter.painted.last.$3 as ParkedMapWidget;
      expect(drawn.data.mapPath, '/maps/spot.png');
    });

    testWidgets('typing the mileage redraws the placed widgets', (tester) async {
      await pumpApp(tester, configureWidgets: (w) {
        w.placed = [PlacedWidget(id: 41, size: '4x2')];
      });
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final before = painter.painted.length;
      expect(before, greaterThan(0));

      // Someone else drove it: the mileage is typed, no trip.
      await tester.runAsync(() => db.recordMileage(1, 49100));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(painter.painted.length, greaterThan(before));
    });

    testWidgets('a placed widget can be changed later', (tester) async {
      await pumpApp(
        tester,
        configureWidgets: (w) => w.placed = [const PlacedWidget(id: 7, size: '2x2')],
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      // A widget placed from the launcher gets the first design of its size.
      expect(HomeWidgetConfig.fromJson((await db.setting('widget:7'))!)!.kind, 'countdown');

      await openWidgets(tester);
      expect(find.text('Countdown'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit widget'), findsOneWidget);
      // Only designs of the same size are offered.
      expect(find.text('Service health'), findsNothing);
      await tester.scrollUntilVisible(find.text('Oil gauge'), 150, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Oil gauge'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Save'), -150, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(HomeWidgetConfig.fromJson((await db.setting('widget:7'))!)!.kind, 'gauge');
      expect(find.text('Oil gauge'), findsOneWidget);
      expect(widgets.backgroundCalls, 0);
    });

    testWidgets('placing a widget from the launcher opens its editor, Save goes home', (tester) async {
      await pumpApp(
        tester,
        configureWidgets: (w) {
          w.placed = [const PlacedWidget(id: 9, size: '4x1')];
          w.first = {'configure': 9};
        },
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit widget'), findsOneWidget);
      expect(find.text('Odometer'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(widgets.backgroundCalls, 1);
    });

    testWidgets('removed widgets are forgotten', (tester) async {
      await pumpApp(tester, configureWidgets: (w) => w.placed = [const PlacedWidget(id: 3, size: '2x3')]);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(await db.setting('widget:3'), isNotNull);
      widgets.placed = [];
      widgets.fireChanged();
      await tester.pumpAndSettle();
      expect(await db.setting('widget:3'), isNull);
    });

    testWidgets('a widget tap opens the car', (tester) async {
      await pumpApp(tester);
      final id = (await db.select(db.vehicles).get()).first.id;
      widgets.fireOpened({'tap': 'vehicle:$id'});
      await tester.pumpAndSettle();
      expect(find.text('Back to garage'), findsOneWidget);
    });
  });

  group('Theme', () {
    Color? titleColor(WidgetTester tester) =>
        tester.widget<Text>(find.text('Appearance')).style?.color;

    testWidgets('Follow phone is the default and tracks the phone',
        (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester);

      expect(AppColors.background, AppPalette.dark.background);

      // The phone flips to light while the app is open.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(AppColors.background, AppPalette.light.background);
    });

    testWidgets('Choosing Dark switches an open screen at once and is saved',
        (tester) async {
      await pumpApp(tester); // the phone is light
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(titleColor(tester), AppPalette.light.text);
      expect(find.text('Follow phone'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      // No restart: the screen that is open took the dark colors.
      expect(AppColors.background, AppPalette.dark.background);
      expect(titleColor(tester), AppPalette.dark.text);
      expect(await tester.runAsync(() => db.setting('theme_mode')), 'dark');

      // Going back to the Garage tab shows dark cards too.
      await tester.tap(find.text('Garage'));
      await tester.pumpAndSettle();
      final card = tester.widget<Text>(find.text('2022 Honda Civic Sport'));
      expect(card.style?.color, AppPalette.dark.text);
    });

    testWidgets('Light stays light when the phone is dark', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(AppColors.background, AppPalette.dark.background);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(AppColors.background, AppPalette.light.background);
      expect(await tester.runAsync(() => db.setting('theme_mode')), 'light');
    });

    testWidgets('A saved Dark choice is used when the app starts',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openDatabase(tester);
      // main.dart reads this same saved value to pick the first theme.
      await tester.runAsync(() => db.setSetting('theme_mode', 'dark'));
      await tester.pumpWidget(CarVitalsApp(
        db: db,
        receipts: FakeReceiptStorage(),
        notifier: FakeNotifier(),
        lookups: FakeWeb().lookupsFor(db),
        tracking: FakeTracking(),
        trackingPermissions: FakePermissions(),
        initialThemeMode: ThemeMode.dark,
      ));
      // The very first frame is already dark, before any data has loaded.
      expect(AppColors.background, AppPalette.dark.background);
      await tester.pumpAndSettle();
      expect(AppColors.background, AppPalette.dark.background);
    });
  });
}
