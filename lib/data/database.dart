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
    MileageReadings,
    ReceiptPhotos,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'car_vitals'));

  /// For tests: pass an in memory executor.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedCatalog(
            this,
            await rootBundle.loadString('assets/vehicle_catalog.json'),
          );
        },
        onUpgrade: (m, from, to) async {
          // Version 2: drivetrain and paint color on Vehicles.
          if (from < 2) {
            await m.addColumn(vehicles, vehicles.drivetrain);
            await m.addColumn(vehicles, vehicles.paintColor);
          }
          // Version 3: mileage readings, and receipt photos in place of the
          // single photo_path column on service records.
          if (from < 3) {
            await m.createTable(mileageReadings);
            await m.createTable(receiptPhotos);
            await customStatement(
              'INSERT INTO receipt_photos (service_record_id, file_path, added_at) '
              "SELECT id, photo_path, CAST(strftime('%s', 'now') AS INTEGER) "
              'FROM service_records WHERE photo_path IS NOT NULL',
            );
            await m.dropColumn(serviceRecords, 'photo_path');
            // Each car's typed mileage so far becomes its first reading.
            await customStatement(
              'INSERT INTO mileage_readings (vehicle_id, mileage, read_at, source) '
              "SELECT id, current_mileage, created_at, 'manual' FROM vehicles",
            );
          }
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

  Future<int> addVehicle(VehiclesCompanion vehicle) =>
      into(vehicles).insert(vehicle);

  /// Writes the fields set in [changes]. Fields left as `Value.absent()` stay
  /// as they are, and `Value(null)` clears a nullable field.
  Future<void> updateVehicle(int id, VehiclesCompanion changes) =>
      (update(vehicles)..where((t) => t.id.equals(id))).write(changes);

  Future<Vehicle?> vehicleById(int id) =>
      (select(vehicles)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Emits whenever a vehicle, service record or reminder changes.
  Stream<void> watchGarageChanges() => tableUpdates(
        TableUpdateQuery.onAllTables([
          vehicles,
          serviceRecords,
          reminders,
          mileageReadings,
          receiptPhotos,
        ]),
      );

  /// Cars you still own.
  Stream<List<Vehicle>> watchVehicles() =>
      (select(vehicles)..where((t) => t.soldDate.isNull())).watch();

  /// Cars you no longer own, newest sale first.
  Stream<List<Vehicle>> watchSoldVehicles() => (select(vehicles)
        ..where((t) => t.soldDate.isNotNull())
        ..orderBy([(t) => OrderingTerm.desc(t.soldDate)]))
      .watch();

  /// Marks a car as no longer owned. Keeps its records, and ends its active
  /// reminders so nothing keeps nagging. The caller must also cancel the
  /// scheduled notifications for those reminders.
  Future<void> markSold(
    int vehicleId, {
    DateTime? soldDate,
    int? soldMileage,
    double? soldPrice,
  }) =>
      transaction(() async {
        await (update(vehicles)..where((t) => t.id.equals(vehicleId))).write(
          VehiclesCompanion(
            soldDate: Value(soldDate ?? DateTime.now()),
            soldMileage: Value(soldMileage),
            soldPrice: Value(soldPrice),
          ),
        );
        await (update(reminders)
              ..where((t) => t.vehicleId.equals(vehicleId)))
            .write(const RemindersCompanion(completed: Value(true)));
      });

  /// Brings a sold car back to the main list. Its reminders stay ended.
  Future<void> restoreVehicle(int vehicleId) =>
      (update(vehicles)..where((t) => t.id.equals(vehicleId)))
          .write(const VehiclesCompanion(soldDate: Value(null)));

  /// Permanently deletes a car with all its service records and reminders
  /// (the foreign keys cascade). This cannot be undone.
  Future<void> deleteVehicle(int vehicleId) =>
      (delete(vehicles)..where((t) => t.id.equals(vehicleId))).go();

  // Mileage.

  /// Saves a typed odometer number: a reading, and the car's current mileage.
  /// Typing a lower number than before is allowed here (the caller checks),
  /// because a typo needs to be correctable.
  Future<void> recordMileage(
    int vehicleId,
    int mileage, {
    DateTime? readAt,
  }) =>
      transaction(() async {
        await into(mileageReadings).insert(
          MileageReadingsCompanion.insert(
            vehicleId: vehicleId,
            mileage: mileage,
            readAt: readAt ?? DateTime.now(),
          ),
        );
        await (update(vehicles)..where((t) => t.id.equals(vehicleId)))
            .write(VehiclesCompanion(currentMileage: Value(mileage)));
      });

  /// The newest reading for each car, keyed by vehicle id.
  Future<Map<int, MileageReading>> latestReadings() async {
    final all = await (select(mileageReadings)
          ..orderBy([(t) => OrderingTerm.asc(t.readAt)]))
        .get();
    return {for (final r in all) r.vehicleId: r};
  }

  // Service records and receipts.

  /// Saves a service record with its receipt photos. Also adds a mileage
  /// reading, and raises the car's current mileage if the record is higher
  /// (an old record logged late never lowers it). Returns the new record id.
  Future<int> addServiceRecord({
    required int vehicleId,
    required String type,
    required DateTime serviceDate,
    required int mileage,
    double? cost,
    String? notes,
    List<String> photoPaths = const [],
  }) =>
      transaction(() async {
        final id = await into(serviceRecords).insert(
          ServiceRecordsCompanion.insert(
            vehicleId: vehicleId,
            type: type,
            serviceDate: serviceDate,
            mileage: mileage,
            cost: Value(cost),
            notes: Value(notes),
          ),
        );
        await into(mileageReadings).insert(
          MileageReadingsCompanion.insert(
            vehicleId: vehicleId,
            mileage: mileage,
            readAt: serviceDate,
            source: const Value('service'),
            serviceRecordId: Value(id),
          ),
        );
        final car = await vehicleById(vehicleId);
        if (car != null && mileage > car.currentMileage) {
          await (update(vehicles)..where((t) => t.id.equals(vehicleId)))
              .write(VehiclesCompanion(currentMileage: Value(mileage)));
        }
        for (final path in photoPaths) {
          await into(receiptPhotos).insert(
            ReceiptPhotosCompanion.insert(serviceRecordId: id, filePath: path),
          );
        }
        return id;
      });

  /// Deletes a record, its reading and its photo rows. Returns the photo file
  /// paths so the caller can delete the files too.
  Future<List<String>> deleteServiceRecord(int id) => transaction(() async {
        final photos = await (select(receiptPhotos)
              ..where((t) => t.serviceRecordId.equals(id)))
            .get();
        await (delete(serviceRecords)..where((t) => t.id.equals(id))).go();
        return [for (final p in photos) p.filePath];
      });

  Future<void> addReceiptPhoto(int serviceRecordId, String filePath) =>
      into(receiptPhotos).insert(
        ReceiptPhotosCompanion.insert(
          serviceRecordId: serviceRecordId,
          filePath: filePath,
        ),
      );

  Future<void> deleteReceiptPhoto(int id) =>
      (delete(receiptPhotos)..where((t) => t.id.equals(id))).go();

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
