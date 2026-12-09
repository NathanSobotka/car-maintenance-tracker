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
}
