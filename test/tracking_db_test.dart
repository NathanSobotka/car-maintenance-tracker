import 'package:car_vitals/data/database.dart';
import 'package:car_vitals/logic/trip_math.dart';
import 'package:car_vitals/services/tracking.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_tracking.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late int car;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    car = await db.addVehicle(VehiclesCompanion.insert(nickname: 'Rogue', year: 2016, currentMileage: const Value(48000)));
  });
  tearDown(() => db.close());

  final t0 = DateTime(2026, 12, 1, 8);

  test('importing saves trips and parking once, and acknowledges them', () async {
    final fake = FakeTracking()
      ..addTrip('trip-1', car, t0, t0.add(const Duration(minutes: 30)), 16093.44)
      ..addParking('park-1', car, 40.1, -75.2, 8, t0.add(const Duration(minutes: 30)))
      ..addTrip('gone', 999, t0, t0, 5000); // a car deleted since
    expect(await importTrackingEvents(db, fake), 3);
    expect(fake.queue, isEmpty);
    final trips = await db.allTrips();
    expect(trips.single.rawMiles, closeTo(10, 1e-9));
    expect((await db.allParking()).single.accuracyMeters, 8);

    // The same event again (the ack was lost): not counted twice.
    fake.addTrip('trip-1', car, t0, t0.add(const Duration(minutes: 30)), 16093.44);
    await importTrackingEvents(db, fake);
    expect(await db.allTrips(), hasLength(1));
  });

  test('a damaged event is dropped without blocking the rest', () async {
    final fake = FakeTracking();
    fake.queue.add({'type': 'trip', 'id': 'bad', 'vehicleId': car, 'startedAt': 'nope'});
    fake.addTrip('good', car, t0, t0.add(const Duration(minutes: 5)), 2000);
    await importTrackingEvents(db, fake);
    expect((await db.allTrips()).single.eventId, 'good');
    expect(fake.queue, isEmpty);
  });

  test('only the newest 10 parking spots are kept per car', () async {
    final fake = FakeTracking();
    for (var i = 0; i < 12; i++) {
      fake.addParking('p$i', car, 40, -75, 5, t0.add(Duration(hours: i)));
    }
    await importTrackingEvents(db, fake);
    final spots = await db.allParking();
    expect(spots, hasLength(10));
    expect(spots.first.eventId, 'p11');
    expect(spots.last.eventId, 'p2');
  });

  group('calibration from typed readings', () {
    Future<void> bluetooth() => db.setTracking(car, trackingMode: 'bluetooth', bluetoothName: 'Car', bluetoothAddress: 'AA');

    Future<void> trip(String id, DateTime start, double miles, {bool test = false}) =>
        db.importTracking(newTrips: [
          TripsCompanion.insert(
            vehicleId: car,
            eventId: id,
            startedAt: start,
            endedAt: start.add(const Duration(hours: 1)),
            rawMiles: miles,
            isTest: Value(test),
          ),
        ], newParking: const []);

    test('learns when GPS and the odometer agree', () async {
      await bluetooth();
      await db.recordMileage(car, 48000, readAt: t0);
      await trip('a', t0.add(const Duration(days: 1)), 150);
      await trip('b', t0.add(const Duration(days: 2)), 147);
      await trip('t', t0.add(const Duration(days: 3)), 500, test: true); // ignored
      await db.recordMileage(car, 48300, readAt: t0.add(const Duration(days: 5)));
      final v = (await db.vehicleById(car))!;
      final expected = learnCalibration(current: 1, typedMiles: 300, rawMiles: 297)!;
      expect(v.gpsCalibration, closeTo(expected, 1e-9));
      expect(v.gpsCalibrationLearnedAt, isNotNull);
    });

    test('a missed trip (big gap) teaches nothing', () async {
      await bluetooth();
      await db.recordMileage(car, 48000, readAt: t0);
      await trip('a', t0.add(const Duration(days: 1)), 100);
      await db.recordMileage(car, 48300, readAt: t0.add(const Duration(days: 5)));
      final v = (await db.vehicleById(car))!;
      expect(v.gpsCalibration, 1.0);
      expect(v.gpsCalibrationLearnedAt, isNull);
    });

    test('a car in manual mode never learns', () async {
      await db.recordMileage(car, 48000, readAt: t0);
      await trip('a', t0.add(const Duration(days: 1)), 297);
      await db.recordMileage(car, 48300, readAt: t0.add(const Duration(days: 5)));
      expect((await db.vehicleById(car))!.gpsCalibrationLearnedAt, isNull);
    });
  });

  test('upgrading from schema 5 adds tracking and keeps the car', () async {
    final old = AppDatabase.forTesting(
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
          raw.execute('PRAGMA user_version = 5');
        },
      ),
    );
    addTearDown(old.close);
    final v = (await old.vehicleById(1))!;
    expect(v.currentMileage, 105000);
    expect(v.gpsCalibration, 1.0);
    expect(v.bluetoothAddress, isNull);
    expect(v.photoWidgetPath, isNull); // schema 7
    await old.importTracking(newTrips: [
      TripsCompanion.insert(vehicleId: 1, eventId: 'x', startedAt: t0, endedAt: t0, rawMiles: 3),
    ], newParking: const []);
    expect(await old.allTrips(), hasLength(1));
  });
}
