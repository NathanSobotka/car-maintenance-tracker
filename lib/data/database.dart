import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'catalog_seeder.dart';
import 'tables.dart';

part 'database.g.dart'; // made by: dart run build_runner build

@DriftDatabase(
  tables: [
    CarMakes,
    CarModels,
    CarTrims,
    Vehicles,
    ServiceRecords,
    Reminders,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'car_tracker'));

  /// For tests: pass an in memory executor.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedCatalog(
            this,
            await rootBundle.loadString('assets/vehicle_catalog.json'),
          );
        },
        beforeOpen: (details) async {
          // SQLite ignores foreign keys (and cascade deletes) unless this is on.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // Catalog lookups for the "add vehicle" form dropdowns.

  Future<List<CarMake>> allMakes() =>
      (select(carMakes)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();

  Future<List<CarModel>> modelsForMake(int makeId) => (select(carModels)
        ..where((t) => t.makeId.equals(makeId))
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .get();

  Future<List<CarTrim>> trimsForModel(int modelId) => (select(carTrims)
        ..where((t) => t.modelId.equals(modelId))
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .get();

  // User data basics.

  Stream<List<Vehicle>> watchVehicles() => select(vehicles).watch();

  Stream<List<ServiceRecord>> watchServiceRecords(int vehicleId) =>
      (select(serviceRecords)
            ..where((t) => t.vehicleId.equals(vehicleId))
            ..orderBy([(t) => OrderingTerm.desc(t.serviceDate)]))
          .watch();

  Stream<List<Reminder>> watchActiveReminders(int vehicleId) =>
      (select(reminders)
            ..where(
              (t) => t.vehicleId.equals(vehicleId) & t.completed.equals(false),
            ))
          .watch();
}
