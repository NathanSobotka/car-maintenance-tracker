import '../../app_scope.dart';
import '../../logic/spec_fields.dart';
import '../../services/epa_service.dart';
import '../../services/nhtsa_service.dart';
import '../../services/recall_service.dart';
import '../garage/garage_models.dart';

/// The make and model words NHTSA and the EPA need, or null when the car has
/// no make or model on it (a car typed in with nothing but a nickname).
RecallTarget? recallTargetFor(VehicleSummary v) {
  final make = v.make?.trim();
  final model = v.model?.trim();
  if (make == null || make.isEmpty || model == null || model.isEmpty) return null;
  return RecallTarget(
    vehicleId: v.id,
    name: v.shortName,
    make: make,
    model: model,
    year: v.row.year,
  );
}

/// Whether the VIN's own make and year agree with the car. A VIN typed wrong,
/// or copied from another car, would otherwise fill in someone else's specs.
String? vinMismatch(VehicleSummary v, VinDecode decode) =>
    _vinMismatch(year: v.row.year, make: v.make, model: v.model, decode: decode);

String? _vinMismatch({
  required int year,
  required String? make,
  required String? model,
  required VinDecode decode,
}) {
  final carMake = make?.trim().toLowerCase();
  final vinMake = decode.make?.trim().toLowerCase();
  final yearDiffers = decode.year != null && decode.year != year;
  final makeDiffers = carMake != null &&
      carMake.isNotEmpty &&
      vinMake != null &&
      !(vinMake.contains(carMake) || carMake.contains(vinMake));
  if (!yearDiffers && !makeDiffers) return null;
  final vinCar = [decode.year, decode.make, decode.model]
      .whereType<Object>()
      .join(' ');
  final thisCar = '$year ${make ?? ''} ${model ?? ''}'.trim();
  return 'This VIN is for a $vinCar, but this car is a $thisCar. '
      'Check the VIN. Nothing was filled in.';
}

/// Fills engine, transmission, drive and body from the car's VIN. Returns the
/// sentence to show the user.
Future<String> fillFromVin(AppScope scope, VehicleSummary v) => fillVinSpecs(
      scope,
      vehicleId: v.id,
      vin: v.row.vin,
      year: v.row.year,
      make: v.make,
      model: v.model,
    );

/// The same, from plain values, for a car just saved that has no summary yet.
Future<String> fillVinSpecs(
  AppScope scope, {
  required int vehicleId,
  required String? vin,
  required int year,
  required String? make,
  required String? model,
}) async {
  final clean = vin?.trim() ?? '';
  if (clean.isEmpty) return 'Add the VIN first (Edit car), then try again.';
  try {
    final decode = await scope.lookups.nhtsa.decodeVin(clean);
    final mismatch =
        _vinMismatch(year: year, make: make, model: model, decode: decode);
    if (mismatch != null) return mismatch;
    if (decode.values.isEmpty) {
      return decode.problem == null
          ? 'NHTSA had nothing for this VIN.'
          : 'NHTSA could not read this VIN: ${decode.problem}';
    }
    final saved = await scope.db.saveLookedUpSpecs(
      vehicleId,
      {for (final e in decode.values.entries) e.key.name: e.value},
      SpecSource.vin.key,
    );
    final kept = decode.values.length - saved;
    return kept > 0
        ? 'Filled $saved from the VIN. Kept $kept you typed.'
        : 'Filled $saved from the VIN.';
  } on LookupException catch (e) {
    return e.message;
  }
}

/// The EPA's mpg numbers. Only these come from the EPA: the VIN is the better
/// source for the engine and drive, so an EPA answer never replaces them.
const _epaFields = {SpecField.mpgCity, SpecField.mpgHighway, SpecField.mpgCombined};

/// The ways this car was sold, for the user to choose from. Empty when the EPA
/// does not list it. Throws [LookupException] when the lookup fails.
Future<List<EpaOption>> epaOptionsFor(AppScope scope, VehicleSummary v) {
  final target = recallTargetFor(v);
  if (target == null) return Future.value(const []);
  return scope.lookups.epa.optionsFor(
    year: target.year,
    make: target.make,
    model: target.model,
  );
}

Future<String> saveEpaChoice(AppScope scope, VehicleSummary v, EpaOption option) async {
  try {
    final epa = await scope.lookups.epa.vehicle(option.id);
    final values = {
      for (final e in epa.values.entries)
        if (_epaFields.contains(e.key)) e.key.name: e.value,
    };
    if (values.isEmpty) return 'The EPA has no fuel economy numbers for that one.';
    final saved = await scope.db.saveLookedUpSpecs(v.id, values, SpecSource.epa.key);
    return 'Filled $saved fuel economy numbers from the EPA.';
  } on LookupException catch (e) {
    return e.message;
  }
}

/// Checks recalls for one car now. Returns the sentence to show the user.
Future<String> checkRecallsNow(AppScope scope, VehicleSummary v) async {
  final target = recallTargetFor(v);
  if (target == null) {
    return 'Recalls are found by make and model. Edit the car and pick them.';
  }
  final check = await scope.lookups.recalls.check(target);
  if (!check.ok) return '${check.failure} Showing the last list.';
  final note = recallNotification(check);
  if (note != null) {
    await scope.notifier.showRecallAlert(
      id: 0x5ec00000 + v.id,
      title: note.title,
      body: note.body,
      payload: 'recalls:${v.id}',
    );
  }
  final open = check.added.length;
  return open == 0 ? 'No new recalls.' : '$open new recall${open == 1 ? '' : 's'} found.';
}
