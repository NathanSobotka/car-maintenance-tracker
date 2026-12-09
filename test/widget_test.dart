import 'package:car_vitals/data/database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('first open seeds the catalog and starts with no vehicles', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.allMakes(), hasLength(27));
    expect(await db.watchVehicles().first, isEmpty);
  });

  test('upgrading from schema 1 keeps the cars and adds the new columns',
      () async {
    // A database exactly as Phase 0 and 1 left it: version 1, no drivetrain
    // or paint color, with one car in it.
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE vehicles (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nickname TEXT NOT NULL,
              year INTEGER NOT NULL,
              make_id INTEGER, model_id INTEGER, trim_id INTEGER,
              custom_make TEXT, custom_model TEXT, custom_trim TEXT,
              vin TEXT,
              current_mileage INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
              tracking_mode TEXT NOT NULL DEFAULT 'manual',
              sold_date INTEGER, sold_mileage INTEGER, sold_price REAL
            )
          ''');
          // Version 1 also had service records (with the old single photo).
          raw.execute('''
            CREATE TABLE service_records (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
              type TEXT NOT NULL,
              service_date INTEGER NOT NULL,
              mileage INTEGER NOT NULL,
              cost REAL, notes TEXT, photo_path TEXT
            )
          ''');
          raw.execute(
            "INSERT INTO vehicles (nickname, year, current_mileage) "
            "VALUES ('Old car', 2010, 90000)",
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(db.close);

    final cars = await db.select(db.vehicles).get();
    expect(cars, hasLength(1));
    expect(cars.single.nickname, 'Old car');
    expect(cars.single.currentMileage, 90000);
    expect(cars.single.drivetrain, isNull);
    expect(cars.single.paintColor, isNull);

    // The new columns can be written and read back.
    await db.updateVehicle(
      cars.single.id,
      const VehiclesCompanion(
        drivetrain: Value('AWD'),
        paintColor: Value('Blue'),
      ),
    );
    final updated = await db.vehicleById(cars.single.id);
    expect(updated!.drivetrain, 'AWD');
    expect(updated.paintColor, 'Blue');
  });
  test('upgrading from schema 2 adds readings and moves receipt photos',
      () async {
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE vehicles (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nickname TEXT NOT NULL,
              year INTEGER NOT NULL,
              make_id INTEGER, model_id INTEGER, trim_id INTEGER,
              custom_make TEXT, custom_model TEXT, custom_trim TEXT,
              vin TEXT, drivetrain TEXT, paint_color TEXT,
              current_mileage INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL DEFAULT 0,
              tracking_mode TEXT NOT NULL DEFAULT 'manual',
              sold_date INTEGER, sold_mileage INTEGER, sold_price REAL
            )
          ''');
          raw.execute('''
            CREATE TABLE service_records (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              vehicle_id INTEGER NOT NULL REFERENCES vehicles (id) ON DELETE CASCADE,
              type TEXT NOT NULL,
              service_date INTEGER NOT NULL,
              mileage INTEGER NOT NULL,
              cost REAL, notes TEXT, photo_path TEXT
            )
          ''');
          raw.execute("INSERT INTO vehicles (nickname, year, current_mileage, created_at) VALUES ('Old car', 2010, 90000, 1700000000)");
          raw.execute("INSERT INTO service_records (vehicle_id, type, service_date, mileage, photo_path) VALUES (1, 'Oil change', 1700000000, 89000, '/old/receipt.jpg')");
          raw.execute("INSERT INTO service_records (vehicle_id, type, service_date, mileage) VALUES (1, 'Tires', 1700000000, 89500)");
          raw.execute('PRAGMA user_version = 2');
        },
      ),
    );
    addTearDown(db.close);

    // The car's typed mileage became its first reading, dated when it was added.
    final readings = await db.select(db.mileageReadings).get();
    expect(readings, hasLength(1));
    expect(readings.single.mileage, 90000);
    expect(readings.single.source, 'manual');
    expect(readings.single.readAt.millisecondsSinceEpoch, 1700000000 * 1000);

    // The old single photo moved into the new table, and the column is gone.
    final photos = await db.select(db.receiptPhotos).get();
    expect(photos.map((p) => p.filePath), ['/old/receipt.jpg']);
    expect(photos.single.serviceRecordId, 1);
    expect(await db.select(db.serviceRecords).get(), hasLength(2));
    final columns = await db
        .customSelect("SELECT name FROM pragma_table_info('service_records')")
        .get();
    expect(columns.map((r) => r.read<String>('name')),
        isNot(contains('photo_path')));
  });

  test('a service record adds a reading and only ever raises the mileage',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final car = await db.addVehicle(
      VehiclesCompanion.insert(
        nickname: 'Car',
        year: 2020,
        currentMileage: const Value(50000),
      ),
    );

    final id = await db.addServiceRecord(
      vehicleId: car,
      type: 'Oil change',
      serviceDate: DateTime(2026, 1, 5),
      mileage: 51000,
      cost: 70,
      photoPaths: ['/a.jpg', '/b.jpg'],
    );
    expect((await db.vehicleById(car))!.currentMileage, 51000);

    // An older record logged late does not lower the mileage.
    await db.addServiceRecord(
      vehicleId: car,
      type: 'Tires',
      serviceDate: DateTime(2025, 6, 1),
      mileage: 40000,
    );
    expect((await db.vehicleById(car))!.currentMileage, 51000);
    expect(await db.select(db.mileageReadings).get(), hasLength(2));
    expect(await db.select(db.receiptPhotos).get(), hasLength(2));

    // Deleting a record removes its reading and photo rows, and returns the
    // file paths to delete.
    final paths = await db.deleteServiceRecord(id);
    expect(paths, ['/a.jpg', '/b.jpg']);
    expect(await db.select(db.receiptPhotos).get(), isEmpty);
    expect(await db.select(db.mileageReadings).get(), hasLength(1));

    // Typing a mileage saves a reading and sets the current mileage.
    await db.recordMileage(car, 52000);
    expect((await db.vehicleById(car))!.currentMileage, 52000);
    expect((await db.latestReadings())[car]!.mileage, 52000);
  });
  test('a new car gets the starting schedule, and a car only has each '
      'service once', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final car = await db.addVehicle(
      VehiclesCompanion.insert(nickname: 'Car', year: 2020),
    );
    final schedule = await db.allIntervals();
    expect(schedule.map((i) => i.serviceType), contains('Oil change'));
    expect(schedule, hasLength(9));
    final oil = schedule.firstWhere((i) => i.serviceType == 'Oil change');
    expect(oil.intervalMiles, 5000);
    expect(oil.intervalMonths, 6);
    expect(oil.defaultMiles, 5000);
    expect(oil.isCustom, isFalse);
    expect(oil.enabled, isTrue);

    await db.addCustomInterval(car,
        serviceType: 'Differential fluid', miles: 30000, months: null);
    expect(await db.allIntervals(), hasLength(10));
    expect(
      () => db.addCustomInterval(car,
          serviceType: 'Oil change', miles: 1, months: null),
      throwsA(anything),
    );

    await db.updateInterval(oil.id, miles: null, months: 12, enabled: false);
    final changed =
        (await db.allIntervals()).firstWhere((i) => i.id == oil.id);
    expect(changed.intervalMiles, isNull);
    expect(changed.intervalMonths, 12);
    expect(changed.enabled, isFalse);
    expect(changed.defaultMiles, 5000); // kept for Reset to default
  });

  test('settings save and read back', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.setting('nudge_enabled'), isNull);
    await db.setSetting('nudge_enabled', 'false');
    await db.setSetting('nudge_enabled', 'true');
    expect(await db.setting('nudge_enabled'), 'true');
  });

  test('upgrading from schema 3 gives every existing car the schedule',
      () async {
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE vehicles (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nickname TEXT NOT NULL,
              year INTEGER NOT NULL,
              make_id INTEGER, model_id INTEGER, trim_id INTEGER,
              custom_make TEXT, custom_model TEXT, custom_trim TEXT,
              vin TEXT, drivetrain TEXT, paint_color TEXT,
              current_mileage INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL DEFAULT 0,
              tracking_mode TEXT NOT NULL DEFAULT 'manual',
              sold_date INTEGER, sold_mileage INTEGER, sold_price REAL
            )
          ''');
          raw.execute("INSERT INTO vehicles (nickname, year, current_mileage) VALUES ('Rogue', 2016, 105000)");
          raw.execute("INSERT INTO vehicles (nickname, year, current_mileage) VALUES ('Old', 2001, 200000)");
          raw.execute('PRAGMA user_version = 3');
        },
      ),
    );
    addTearDown(db.close);

    final schedule = await db.allIntervals();
    expect(schedule.where((i) => i.vehicleId == 1), hasLength(9));
    expect(schedule.where((i) => i.vehicleId == 2), hasLength(9));
    expect((await db.vehicleById(1))!.currentMileage, 105000);
    expect(await db.setting('nudge_enabled'), isNull);
  });
  group('specs and recalls', () {
    late AppDatabase db;
    late int car;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      car = await db.addVehicle(
        VehiclesCompanion.insert(nickname: 'Rogue', year: 2016),
      );
    });
    tearDown(() => db.close());

    RecallsCompanion recall(String number, {String summary = 'Seat issue'}) =>
        RecallsCompanion.insert(
          vehicleId: car,
          campaignNumber: number,
          summary: Value(summary),
        );

    test('a typed spec is saved, replaced and removed', () async {
      await db.saveUserSpec(car, 'oilType', ' 0W-20 ');
      var specs = await db.allSpecs();
      expect(specs.single.value, '0W-20');
      expect(specs.single.source, 'user');
      expect(specs.single.verified, isFalse);

      await db.setSpecVerified(specs.single.id, true);
      expect((await db.allSpecs()).single.verified, isTrue);

      // Changing the value clears the tick: it has not been checked.
      await db.saveUserSpec(car, 'oilType', '5W-30');
      specs = await db.allSpecs();
      expect(specs.single.value, '5W-30');
      expect(specs.single.verified, isFalse);

      await db.saveUserSpec(car, 'oilType', '   ');
      expect(await db.allSpecs(), isEmpty);
    });

    test('a lookup fills specs but never overwrites what you typed', () async {
      await db.saveUserSpec(car, 'engineSize', '2.0 L (typed)');
      final saved = await db.saveLookedUpSpecs(
        car,
        {'engineSize': '2.5 L', 'cylinders': '4', 'driveType': '  '},
        'vin',
      );
      expect(saved, 1); // only cylinders: engine size is yours, drive is blank
      final byKey = {for (final s in await db.allSpecs()) s.specKey: s};
      expect(byKey['engineSize']!.value, '2.0 L (typed)');
      expect(byKey['engineSize']!.source, 'user');
      expect(byKey['cylinders']!.source, 'vin');
      expect(byKey.containsKey('driveType'), isFalse);

      // A later lookup replaces an older lookup value and resets the tick.
      await db.setSpecVerified(byKey['cylinders']!.id, true);
      await db.saveLookedUpSpecs(car, {'cylinders': '6'}, 'epa');
      final again = (await db.allSpecs()).firstWhere((s) => s.specKey == 'cylinders');
      expect([again.value, again.source, again.verified], ['6', 'epa', false]);
    });

    test('a recall check adds new recalls and reports only those', () async {
      var added = await db.mergeRecalls(car, [recall('16V244000'), recall('17V716000')]);
      expect(added.map((r) => r.campaignNumber), ['16V244000', '17V716000']);
      expect((await db.allRecalls()).every((r) => r.status == 'new'), isTrue);

      added = await db.mergeRecalls(car, [recall('16V244000'), recall('23V093000')]);
      expect(added.map((r) => r.campaignNumber), ['23V093000']);
      expect(await db.allRecalls(), hasLength(3));
    });

    test('a recall you marked fixed stays fixed, and its text can update',
        () async {
      await db.mergeRecalls(car, [recall('16V244000')]);
      final id = (await db.allRecalls()).single.id;
      await db.setRecallStatus(id, 'fixed');

      final added = await db.mergeRecalls(car, [recall('16V244000', summary: 'Reworded')]);
      expect(added, isEmpty);
      final r = (await db.allRecalls()).single;
      expect(r.status, 'fixed');
      expect(r.summary, 'Reworded');
    });

    test('opening the list marks new recalls seen, nothing else', () async {
      await db.mergeRecalls(car, [recall('A'), recall('B'), recall('C')]);
      final all = await db.allRecalls();
      await db.setRecallStatus(all[1].id, 'dismissed');
      await db.markRecallsSeen(car);
      final byNumber = {for (final r in await db.allRecalls()) r.campaignNumber: r.status};
      expect(byNumber, {'A': 'seen', 'B': 'dismissed', 'C': 'seen'});
    });

    test('deleting a car deletes its specs and recalls', () async {
      await db.saveUserSpec(car, 'oilType', '0W-20');
      await db.mergeRecalls(car, [recall('16V244000')]);
      await db.deleteVehicle(car);
      expect(await db.allSpecs(), isEmpty);
      expect(await db.allRecalls(), isEmpty);
    });
  });

  test('upgrading from schema 4 adds specs and recalls and keeps the car',
      () async {
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
            CREATE TABLE vehicles (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nickname TEXT NOT NULL,
              year INTEGER NOT NULL,
              make_id INTEGER, model_id INTEGER, trim_id INTEGER,
              custom_make TEXT, custom_model TEXT, custom_trim TEXT,
              vin TEXT, drivetrain TEXT, paint_color TEXT,
              current_mileage INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL DEFAULT 0,
              tracking_mode TEXT NOT NULL DEFAULT 'manual',
              sold_date INTEGER, sold_mileage INTEGER, sold_price REAL
            )
          ''');
          raw.execute("INSERT INTO vehicles (nickname, year, current_mileage) VALUES ('Rogue', 2016, 105000)");
          raw.execute('PRAGMA user_version = 4');
        },
      ),
    );
    addTearDown(db.close);

    expect((await db.vehicleById(1))!.currentMileage, 105000);
    await db.saveUserSpec(1, 'oilType', '0W-20');
    await db.mergeRecalls(1, [
      RecallsCompanion.insert(vehicleId: 1, campaignNumber: '16V244000'),
    ]);
    expect(await db.allSpecs(), hasLength(1));
    expect(await db.allRecalls(), hasLength(1));
  });
}
