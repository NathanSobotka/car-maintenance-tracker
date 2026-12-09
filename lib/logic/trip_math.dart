/// Trip miles and the GPS calibration (DESIGN.md, Phase 7 build design).
/// Pure Dart, unit tested.
library;

const double metersPerMile = 1609.344;

/// One recorded drive, as far as the estimate cares.
class TripPoint {
  const TripPoint({
    required this.startedAt,
    required this.endedAt,
    required this.rawMiles,
    this.isTest = false,
  });

  final DateTime startedAt;
  final DateTime endedAt;

  /// What GPS measured, before the car's calibration.
  final double rawMiles;

  /// A test trip (walking, or driving without the car's Bluetooth). Never
  /// counts toward the car's mileage.
  final bool isTest;
}

/// The calibration stays inside this range, so one bad reading cannot wreck it.
const double minCalibration = 0.95;
const double maxCalibration = 1.05;

/// Learning needs at least this many GPS miles between two typed readings.
const double minLearnMiles = 25;

/// The typed miles and the GPS miles must agree this closely (10 percent).
/// A bigger gap means a missed trip or a passenger's phone, not GPS error.
const double maxLearnGap = 0.10;

/// The most a single learning step can move the factor toward the new ratio.
const double maxLearnWeight = 0.5;

/// Raw GPS miles of the real (not test) trips that started at or after
/// [since] and, when [until] is given, ended at or before it.
double rawMilesBetween(List<TripPoint> trips, DateTime since, [DateTime? until]) {
  var total = 0.0;
  for (final t in trips) {
    if (t.isTest) continue;
    if (t.startedAt.isBefore(since)) continue;
    if (until != null && t.endedAt.isAfter(until)) continue;
    total += t.rawMiles;
  }
  return total;
}

/// The estimated odometer: the newest typed reading plus the calibrated
/// miles of the trips since it.
double estimatedMileage({
  required int typedMileage,
  required DateTime typedAt,
  required List<TripPoint> trips,
  required double calibration,
}) =>
    typedMileage + rawMilesBetween(trips, typedAt) * calibration;

/// A new calibration from two typed readings and the GPS miles between them,
/// or null when this pair should not teach anything (too few miles, or too
/// big a gap to be GPS error).
double? learnCalibration({
  required double current,
  required int typedMiles,
  required double rawMiles,
}) {
  if (rawMiles < minLearnMiles || typedMiles <= 0) return null;
  final ratio = typedMiles / rawMiles;
  if ((ratio - 1).abs() > maxLearnGap) return null;
  // More miles, more weight: 1,000 GPS miles or more gives the full half.
  final weight = (rawMiles / 1000).clamp(0.05, maxLearnWeight);
  final blended = current * (1 - weight) + ratio * weight;
  return blended.clamp(minCalibration, maxCalibration).toDouble();
}

/// The calibration in plain words for the Details tab.
String calibrationText(double factor, {required bool learned}) {
  if (!learned) return 'Not calibrated yet. Type your odometer now and then.';
  final percent = ((factor - 1) * 100).abs();
  if (percent < 0.05) return 'GPS matches your odometer';
  final shown = percent.toStringAsFixed(1);
  return factor > 1
      ? 'GPS reads about $shown% low, corrected'
      : 'GPS reads about $shown% high, corrected';
}
