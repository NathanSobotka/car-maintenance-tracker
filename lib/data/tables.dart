import 'package:drift/drift.dart';

// Catalog tables: filled from assets/vehicle_catalog.json the first time the app runs.

class CarMakes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

class CarModels extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get makeId =>
      integer().references(CarMakes, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get yearStart => integer()();
  // Null means the model is still sold.
  IntColumn get yearEnd => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {makeId, name},
      ];
}

class CarTrims extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get modelId =>
      integer().references(CarModels, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {modelId, name},
      ];
}

// User data tables.

class Vehicles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nickname => text()();
  IntColumn get year => integer()();

  // Pick from the catalog when the car is in it...
  IntColumn get makeId => integer().nullable().references(CarMakes, #id)();
  IntColumn get modelId => integer().nullable().references(CarModels, #id)();
  IntColumn get trimId => integer().nullable().references(CarTrims, #id)();

  // ...or type it in when it is not (older, rare, or imported cars).
  TextColumn get customMake => text().nullable()();
  TextColumn get customModel => text().nullable()();
  TextColumn get customTrim => text().nullable()();

  TextColumn get vin => text().nullable()();

  // Typed by the user ('FWD', 'RWD', 'AWD', '4WD') until a real source (the VIN
  // decode in Phase 6) fills them. Added in schema version 2.
  TextColumn get drivetrain => text().nullable()();
  TextColumn get paintColor => text().nullable()();

  // The car's own photo (schema 7). The original is the cropped photo, the
  // cutout has the background removed (null when the user kept the whole
  // photo), and the widget copy is a small version for home screen widgets.
  TextColumn get photoOriginalPath => text().nullable()();
  TextColumn get photoCutoutPath => text().nullable()();
  TextColumn get photoWidgetPath => text().nullable()();

  IntColumn get currentMileage => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  // How mileage is kept up to date: 'bluetooth' (automatic trips) or 'manual'
  // (typed readings only). Manual is the default so a car with no Bluetooth
  // works from day one.
  TextColumn get trackingMode => text().withDefault(const Constant('manual'))();

  // The car's Bluetooth (schema 6). A drive is tracked while the phone is
  // connected to it, when trackingMode is 'bluetooth'.
  TextColumn get bluetoothName => text().nullable()();
  TextColumn get bluetoothAddress => text().nullable()();

  // Trip miles are multiplied by this. Learned from typed odometer readings,
  // kept between 0.95 and 1.05 (schema 6). Null learnedAt: never learned.
  RealColumn get gpsCalibration => real().withDefault(const Constant(1.0))();
  DateTimeColumn get gpsCalibrationLearnedAt => dateTime().nullable()();

  // Set when the car is sold or otherwise no longer owned. The car is hidden
  // from the main list but its history is kept. Null means still owned.
  DateTimeColumn get soldDate => dateTime().nullable()();
  IntColumn get soldMileage => integer().nullable()();
  RealColumn get soldPrice => real().nullable()();
}

class ServiceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get type => text()(); // oil change, tires, brakes, ...
  DateTimeColumn get serviceDate => dateTime()();
  IntColumn get mileage => integer()();
  RealColumn get cost => real().nullable()();
  TextColumn get notes => text().nullable()();
}

class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get serviceType => text()();

  // At least one of these must be set (see customConstraints below).
  DateTimeColumn get dueDate => dateTime().nullable()();
  IntColumn get dueMileage => integer().nullable()();

  // Optional repeat, for example every 6 months or every 5000 miles.
  IntColumn get repeatMonths => integer().nullable()();
  IntColumn get repeatMiles => integer().nullable()();

  BoolColumn get completed => boolean().withDefault(const Constant(false))();

  // The id used with flutter_local_notifications, so it can be cancelled later.
  IntColumn get notificationId => integer().nullable()();

  @override
  List<String> get customConstraints => [
        'CHECK (due_date IS NOT NULL OR due_mileage IS NOT NULL)',
      ];
}

/// Every odometer number the user types, and the mileage on each service
/// record. The daily average (Phase 4) is worked out from these. Added in
/// schema version 3.
class MileageReadings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  IntColumn get mileage => integer()();
  DateTimeColumn get readAt => dateTime()();

  // 'manual' (typed), 'service' (from a service record) or, in Phase 7,
  // 'trip' (estimated).
  TextColumn get source => text().withDefault(const Constant('manual'))();

  // Set for 'service' readings, so deleting the record removes its reading.
  IntColumn get serviceRecordId => integer()
      .nullable()
      .references(ServiceRecords, #id, onDelete: KeyAction.cascade)();
}

/// Photos of a receipt. A service record can have several. The files live in
/// the app's own folder, resized to about 1,600 px on the longest side.
/// Replaces the old single photoPath column. Added in schema version 3.
class ReceiptPhotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get serviceRecordId =>
      integer().references(ServiceRecords, #id, onDelete: KeyAction.cascade)();
  TextColumn get filePath => text()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

/// A paper kept in the Glovebox: a photo of the registration, insurance card
/// and so on. vehicleId is null for a paper not tied to one car. Added in
/// schema version 8.
class GloveboxItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId => integer()
      .nullable()
      .references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get filePath => text()();
  DateTimeColumn get expiresOn => dateTime().nullable()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Each car's maintenance schedule: how often each service is due, in miles,
/// months or both (whichever comes first). New cars start with generic
/// starting values (see default_schedule.dart), labeled as such, which the
/// user can change. Added in schema version 4.
class MaintenanceIntervals extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get serviceType => text()();
  IntColumn get intervalMiles => integer().nullable()();
  IntColumn get intervalMonths => integer().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  /// Added by the user, not one of the starting services.
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  /// The starting values, for "Reset to default". Null for custom services.
  IntColumn get defaultMiles => integer().nullable()();
  IntColumn get defaultMonths => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {vehicleId, serviceType},
      ];
}

/// Small app wide settings, as text. Added in schema version 4.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// One spec of a car, such as its engine size or oil type. Added in schema
/// version 5. [source] says where the value came from ("vin", "epa" or "user"),
/// and [verified] is the user's tick that they checked it.
class VehicleSpecs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();

  /// A `SpecField` name, for example "engineSize".
  TextColumn get specKey => text()();
  TextColumn get value => text()();
  TextColumn get source => text()();
  BoolColumn get verified => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {vehicleId, specKey},
      ];
}

/// A safety recall found for a car. Added in schema version 5. [status] is
/// "new" (not looked at yet), "seen", "fixed" or "dismissed". Recalls found by
/// make, model and year say a recall exists for that kind of car, not whether
/// this one was repaired, so the user marks it fixed.
class Recalls extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get campaignNumber => text()();
  TextColumn get component => text().withDefault(const Constant(''))();
  TextColumn get summary => text().withDefault(const Constant(''))();
  TextColumn get consequence => text().withDefault(const Constant(''))();
  TextColumn get remedy => text().withDefault(const Constant(''))();
  TextColumn get manufacturer => text().withDefault(const Constant(''))();
  BoolColumn get parkIt => boolean().withDefault(const Constant(false))();
  DateTimeColumn get reportDate => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('new'))();
  DateTimeColumn get firstSeenAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {vehicleId, campaignNumber},
      ];
}

/// One drive measured with GPS while the phone was connected to the car.
/// Added in schema version 6. [eventId] comes from the tracking side and is
/// unique, so importing the same drive twice cannot count it twice.
class Trips extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get eventId => text().unique()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();

  /// What GPS measured, before the car's calibration.
  RealColumn get rawMiles => real()();

  /// A test trip from Settings. Shown, never counted.
  BoolColumn get isTest => boolean().withDefault(const Constant(false))();
}

/// Where a car was parked, saved when the phone left its Bluetooth. Added in
/// schema version 6. Only the newest 10 per car are kept.
class ParkedLocations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get vehicleId =>
      integer().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get eventId => text().unique()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();

  /// The GPS fix's 68 percent radius, or null when unknown.
  RealColumn get accuracyMeters => real().nullable()();
  DateTimeColumn get parkedAt => dateTime()();
}
