import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../logic/trip_math.dart' show learnCalibration;
import 'catalog_seeder.dart';
import 'default_schedule.dart';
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
    MaintenanceIntervals,
    AppSettings,
    VehicleSpecs,
    Recalls,
    Trips,
    ParkedLocations,
    GloveboxItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'car_vitals'));

  /// For tests: pass an in memory executor.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 8;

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
          // Version 4: maintenance schedules (seeded for every existing car)
          // and app settings.
          if (from < 4) {
            await m.createTable(maintenanceIntervals);
            await m.createTable(appSettings);
            final cars = await customSelect('SELECT id FROM vehicles').get();
            for (final car in cars) {
              await _seedScheduleSql(car.read<int>('id'));
            }
          }
          // Version 5: specs (with where each came from) and recalls.
          if (from < 5) {
            await m.createTable(vehicleSpecs);
            await m.createTable(recalls);
          }
          // Version 6: Bluetooth trip tracking, calibration and parking.
          if (from < 6) {
            await m.addColumn(vehicles, vehicles.bluetoothName);
            await m.addColumn(vehicles, vehicles.bluetoothAddress);
            await m.addColumn(vehicles, vehicles.gpsCalibration);
            await m.addColumn(vehicles, vehicles.gpsCalibrationLearnedAt);
            await m.createTable(trips);
            await m.createTable(parkedLocations);
          }
          // Version 7: the car's own photo.
          if (from < 7) {
            await m.addColumn(vehicles, vehicles.photoOriginalPath);
            await m.addColumn(vehicles, vehicles.photoCutoutPath);
            await m.addColumn(vehicles, vehicles.photoWidgetPath);
          }
          // Version 8: the Glovebox.
          if (from < 8) await m.createTable(gloveboxItems);
        },
        beforeOpen: (details) async {
          // SQLite ignores foreign keys (and cascade deletes) unless this is on.
          await customStatement('PRAGMA foreign_keys = ON');
          // The app and the after-drive refresh (background.dart) can have
          // the file open at once: wait for the other instead of failing.
          await customStatement('PRAGMA busy_timeout = 5000');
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

  /// Adds a car and gives it the starting maintenance schedule.
  Future<int> addVehicle(VehiclesCompanion vehicle) => transaction(() async {
        final id = await into(vehicles).insert(vehicle);
        await _seedScheduleSql(id);
        return id;
      });

  /// Plain SQL with named columns, so the version 4 migration keeps working
  /// after later versions add columns to the table.
  Future<void> _seedScheduleSql(int vehicleId) async {
    for (final (service, miles, months) in defaultSchedule) {
      await customStatement(
        'INSERT OR IGNORE INTO maintenance_intervals '
        '(vehicle_id, service_type, interval_miles, interval_months, '
        'enabled, is_custom, default_miles, default_months) '
        'VALUES (?, ?, ?, ?, 1, 0, ?, ?)',
        [vehicleId, service, miles, months, miles, months],
      );
    }
  }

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
          maintenanceIntervals,
          appSettings,
          vehicleSpecs,
          recalls,
          trips,
          parkedLocations,
          gloveboxItems,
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
  /// Saves the car's photo paths. The caller deletes the files they replace.
  Future<void> setCarPhoto(
    int vehicleId, {
    required String original,
    String? cutout,
    required String widget,
  }) =>
      (update(vehicles)..where((t) => t.id.equals(vehicleId))).write(
        VehiclesCompanion(
          photoOriginalPath: Value(original),
          photoCutoutPath: Value(cutout),
          photoWidgetPath: Value(widget),
        ),
      );

  Future<void> clearCarPhoto(int vehicleId) =>
      (update(vehicles)..where((t) => t.id.equals(vehicleId))).write(
        const VehiclesCompanion(
          photoOriginalPath: Value(null),
          photoCutoutPath: Value(null),
          photoWidgetPath: Value(null),
        ),
      );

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
        final at = readAt ?? DateTime.now();
        await _learnCalibration(vehicleId, mileage, at);
        await into(mileageReadings).insert(
          MileageReadingsCompanion.insert(
            vehicleId: vehicleId,
            mileage: mileage,
            readAt: at,
          ),
        );
        await (update(vehicles)..where((t) => t.id.equals(vehicleId)))
            .write(VehiclesCompanion(currentMileage: Value(mileage)));
      });

  /// A typed odometer reading for a car in Bluetooth mode: compares the miles
  /// since the previous reading with the GPS miles of the trips between them,
  /// and updates the car's calibration when they agree closely enough
  /// (`learnCalibration`).
  Future<void> _learnCalibration(int vehicleId, int mileage, DateTime at) async {
    final car = await vehicleById(vehicleId);
    if (car == null || car.trackingMode != 'bluetooth') return;
    final previous = await (select(mileageReadings)
          ..where((t) => t.vehicleId.equals(vehicleId) & t.readAt.isSmallerThanValue(at))
          ..orderBy([(t) => OrderingTerm.desc(t.readAt)])
          ..limit(1))
        .getSingleOrNull();
    if (previous == null) return;
    final between = await (select(trips)
          ..where((t) =>
              t.vehicleId.equals(vehicleId) &
              t.isTest.equals(false) &
              t.startedAt.isBiggerOrEqualValue(previous.readAt) &
              t.endedAt.isSmallerOrEqualValue(at)))
        .get();
    final raw = between.fold<double>(0, (sum, t) => sum + t.rawMiles);
    final learned = learnCalibration(
      current: car.gpsCalibration,
      typedMiles: mileage - previous.mileage,
      rawMiles: raw,
    );
    if (learned == null) return;
    await (update(vehicles)..where((t) => t.id.equals(vehicleId))).write(
      VehiclesCompanion(
        gpsCalibration: Value(learned),
        gpsCalibrationLearnedAt: Value(at),
      ),
    );
  }

  // Trips and parking.

  Future<List<Trip>> allTrips() =>
      (select(trips)..orderBy([(t) => OrderingTerm.desc(t.startedAt)])).get();

  Future<List<ParkedLocation>> allParking() =>
      (select(parkedLocations)..orderBy([(t) => OrderingTerm.desc(t.parkedAt)])).get();

  /// Saves what the tracking side measured. An event already saved is
  /// skipped, and an event for a car that is gone is dropped. Keeps the
  /// newest [keepParking] parking spots per car.
  Future<void> importTracking({
    required List<TripsCompanion> newTrips,
    required List<ParkedLocationsCompanion> newParking,
    int keepParking = 10,
  }) =>
      transaction(() async {
        final ids = {for (final v in await select(vehicles).get()) v.id};
        for (final t in newTrips) {
          if (!ids.contains(t.vehicleId.value)) continue;
          await into(trips).insert(t, mode: InsertMode.insertOrIgnore);
        }
        final touched = <int>{};
        for (final p in newParking) {
          if (!ids.contains(p.vehicleId.value)) continue;
          await into(parkedLocations).insert(p, mode: InsertMode.insertOrIgnore);
          touched.add(p.vehicleId.value);
        }
        for (final id in touched) {
          final spots = await (select(parkedLocations)
                ..where((t) => t.vehicleId.equals(id))
                ..orderBy([(t) => OrderingTerm.desc(t.parkedAt)]))
              .get();
          for (final old in spots.skip(keepParking)) {
            await (delete(parkedLocations)..where((t) => t.id.equals(old.id))).go();
          }
        }
      });

  Future<void> deleteTrip(int id) =>
      (delete(trips)..where((t) => t.id.equals(id))).go();

  /// Links a car to its Bluetooth (or unlinks it with nulls) and sets how
  /// its mileage is kept.
  Future<void> setTracking(
    int vehicleId, {
    required String trackingMode,
    String? bluetoothName,
    String? bluetoothAddress,
  }) =>
      (update(vehicles)..where((t) => t.id.equals(vehicleId))).write(
        VehiclesCompanion(
          trackingMode: Value(trackingMode),
          bluetoothName: Value(bluetoothName),
          bluetoothAddress: Value(bluetoothAddress),
        ),
      );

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

  // Maintenance schedule.

  Future<List<MaintenanceInterval>> allIntervals() =>
      select(maintenanceIntervals).get();

  /// Changes how often a service is due. At least one of [miles] and
  /// [months] must be set (the edit sheet checks).
  Future<void> updateInterval(
    int id, {
    required int? miles,
    required int? months,
    required bool enabled,
  }) =>
      (update(maintenanceIntervals)..where((t) => t.id.equals(id))).write(
        MaintenanceIntervalsCompanion(
          intervalMiles: Value(miles),
          intervalMonths: Value(months),
          enabled: Value(enabled),
        ),
      );

  /// Adds the user's own service to a car's schedule. Throws if the car
  /// already has a service with that name.
  Future<int> addCustomInterval(
    int vehicleId, {
    required String serviceType,
    required int? miles,
    required int? months,
  }) =>
      into(maintenanceIntervals).insert(
        MaintenanceIntervalsCompanion.insert(
          vehicleId: vehicleId,
          serviceType: serviceType,
          intervalMiles: Value(miles),
          intervalMonths: Value(months),
          isCustom: const Value(true),
        ),
      );

  Future<void> deleteInterval(int id) =>
      (delete(maintenanceIntervals)..where((t) => t.id.equals(id))).go();

  // One off reminders.

  Future<int> addReminder(
    int vehicleId, {
    required String serviceType,
    DateTime? dueDate,
    int? dueMileage,
  }) =>
      into(reminders).insert(
        RemindersCompanion.insert(
          vehicleId: vehicleId,
          serviceType: serviceType,
          dueDate: Value(dueDate),
          dueMileage: Value(dueMileage),
        ),
      );

  Future<void> completeReminder(int id) =>
      (update(reminders)..where((t) => t.id.equals(id)))
          .write(const RemindersCompanion(completed: Value(true)));

  Future<void> reopenReminder(int id) =>
      (update(reminders)..where((t) => t.id.equals(id)))
          .write(const RemindersCompanion(completed: Value(false)));

  Future<void> deleteReminder(int id) =>
      (delete(reminders)..where((t) => t.id.equals(id))).go();

  // Specs.

  Future<List<VehicleSpec>> allSpecs() => select(vehicleSpecs).get();

  /// Saves one spec the user typed. An empty value removes it.
  Future<void> saveUserSpec(int vehicleId, String key, String value) async {
    final text = value.trim();
    if (text.isEmpty) {
      await (delete(vehicleSpecs)
            ..where((t) => t.vehicleId.equals(vehicleId) & t.specKey.equals(key)))
          .go();
      return;
    }
    await into(vehicleSpecs).insert(
      VehicleSpecsCompanion.insert(
        vehicleId: vehicleId,
        specKey: key,
        value: text,
        source: 'user',
      ),
      onConflict: DoUpdate(
        (_) => VehicleSpecsCompanion(
          value: Value(text),
          source: const Value('user'),
          // A changed value has not been checked yet.
          verified: const Value(false),
          updatedAt: Value(DateTime.now()),
        ),
        target: [vehicleSpecs.vehicleId, vehicleSpecs.specKey],
      ),
    );
  }

  /// Saves what a lookup found ([source] is "vin" or "epa"). A lookup never
  /// overwrites something the user typed. Returns how many were saved.
  Future<int> saveLookedUpSpecs(
    int vehicleId,
    Map<String, String> values,
    String source,
  ) async {
    return transaction(() async {
      final existing = await (select(vehicleSpecs)
            ..where((t) => t.vehicleId.equals(vehicleId)))
          .get();
      final typed = {
        for (final s in existing)
          if (s.source == 'user') s.specKey,
      };
      var saved = 0;
      for (final entry in values.entries) {
        if (typed.contains(entry.key) || entry.value.trim().isEmpty) continue;
        await into(vehicleSpecs).insert(
          VehicleSpecsCompanion.insert(
            vehicleId: vehicleId,
            specKey: entry.key,
            value: entry.value.trim(),
            source: source,
          ),
          onConflict: DoUpdate(
            (_) => VehicleSpecsCompanion(
              value: Value(entry.value.trim()),
              source: Value(source),
              verified: const Value(false),
              updatedAt: Value(DateTime.now()),
            ),
            target: [vehicleSpecs.vehicleId, vehicleSpecs.specKey],
          ),
        );
        saved++;
      }
      return saved;
    });
  }

  Future<void> setSpecVerified(int id, bool verified) =>
      (update(vehicleSpecs)..where((t) => t.id.equals(id)))
          .write(VehicleSpecsCompanion(verified: Value(verified)));

  Future<void> deleteSpec(int id) =>
      (delete(vehicleSpecs)..where((t) => t.id.equals(id))).go();

  // Recalls.

  Future<List<Recall>> allRecalls() => select(recalls).get();

  /// Adds the recalls a check found. A campaign already saved keeps its status
  /// (so a recall marked fixed stays fixed). Returns the ones never seen
  /// before, for the notification.
  Future<List<Recall>> mergeRecalls(
    int vehicleId,
    List<RecallsCompanion> found,
  ) {
    return transaction(() async {
      final existing = await (select(recalls)
            ..where((t) => t.vehicleId.equals(vehicleId)))
          .get();
      final known = {for (final r in existing) r.campaignNumber: r};
      final added = <Recall>[];
      for (final r in found) {
        final number = r.campaignNumber.value;
        final old = known[number];
        if (old == null) {
          final id = await into(recalls).insert(r);
          added.add(await (select(recalls)..where((t) => t.id.equals(id))).getSingle());
        } else {
          // The maker may reword it. The user's status stays.
          await (update(recalls)..where((t) => t.id.equals(old.id))).write(
            RecallsCompanion(
              component: r.component,
              summary: r.summary,
              consequence: r.consequence,
              remedy: r.remedy,
              manufacturer: r.manufacturer,
              parkIt: r.parkIt,
              reportDate: r.reportDate,
            ),
          );
        }
      }
      return added;
    });
  }

  Future<void> setRecallStatus(int id, String status) =>
      (update(recalls)..where((t) => t.id.equals(id)))
          .write(RecallsCompanion(status: Value(status)));

  /// Opening the list counts as seeing every new recall for the car.
  Future<void> markRecallsSeen(int vehicleId) => (update(recalls)
        ..where((t) => t.vehicleId.equals(vehicleId) & t.status.equals('new')))
      .write(const RecallsCompanion(status: Value('seen')));

  // Glovebox.

  Future<List<GloveboxItem>> allGloveboxItems() => (select(gloveboxItems)
        ..orderBy([(t) => OrderingTerm.asc(t.title), (t) => OrderingTerm.asc(t.id)]))
      .get();

  Future<int> addGloveboxItem({
    required int? vehicleId,
    required String title,
    required String filePath,
    DateTime? expiresOn,
  }) =>
      into(gloveboxItems).insert(GloveboxItemsCompanion.insert(
        vehicleId: Value(vehicleId),
        title: title,
        filePath: filePath,
        expiresOn: Value(expiresOn),
      ));

  Future<void> setGloveboxExpiry(int id, DateTime? expiresOn) =>
      (update(gloveboxItems)..where((t) => t.id.equals(id)))
          .write(GloveboxItemsCompanion(expiresOn: Value(expiresOn)));

  Future<void> deleteGloveboxItem(int id) =>
      (delete(gloveboxItems)..where((t) => t.id.equals(id))).go();

  // Settings.

  Future<String?> setting(String key) async => (await (select(appSettings)
            ..where((t) => t.key.equals(key)))
          .getSingleOrNull())
      ?.value;

  Future<void> setSetting(String key, String value) => into(appSettings)
      .insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));

  /// Every setting whose key starts with [prefix], key to value.
  Future<Map<String, String>> settingsWithPrefix(String prefix) async {
    final rows = await (select(appSettings)..where((t) => t.key.like('${prefix.replaceAll('%', r'\%').replaceAll('_', r'\_')}%', escapeChar: r'\'))).get();
    return {for (final r in rows) r.key: r.value};
  }

  Future<void> deleteSetting(String key) =>
      (delete(appSettings)..where((t) => t.key.equals(key))).go();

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
