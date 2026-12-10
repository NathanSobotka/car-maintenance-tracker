import 'package:car_vitals/logic/trip_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('rawMilesSince', () {
    final start = DateTime(2026, 12, 9, 17);
    TripPoint trip(int fromMin, int toMin, double miles, {bool test = false}) => TripPoint(
          startedAt: start.add(Duration(minutes: fromMin)),
          endedAt: start.add(Duration(minutes: toMin)),
          rawMiles: miles,
          isTest: test,
        );

    test('a trip after the reading counts whole', () {
      expect(rawMilesSince([trip(10, 40, 12)], start), 12);
    });

    test('odometer typed in the car after the phone connected keeps the drive', () {
      // Connected at 0, typed at 6 of a 30 minute, 10 mile drive.
      final miles = rawMilesSince([trip(0, 30, 10)], start.add(const Duration(minutes: 6)));
      expect(miles, closeTo(8, 0.001));
    });

    test('trips that ended before the reading and test trips never count', () {
      expect(rawMilesSince([trip(-60, -30, 20), trip(5, 20, 3, test: true)], start), 0);
    });
  });

  final day = DateTime(2026, 12, 1);
  TripPoint trip(int dayOffset, double miles, {bool test = false}) => TripPoint(
        startedAt: day.add(Duration(days: dayOffset, hours: 8)),
        endedAt: day.add(Duration(days: dayOffset, hours: 9)),
        rawMiles: miles,
        isTest: test,
      );

  group('trip miles', () {
    final trips = [trip(0, 10), trip(1, 12.5), trip(2, 4, test: true), trip(3, 7)];

    test('counts trips after the reading, never test trips', () {
      expect(rawMilesBetween(trips, day), 29.5);
      expect(rawMilesBetween(trips, day.add(const Duration(days: 1))), 19.5);
    });

    test('a window leaves out trips that ended after it', () {
      expect(rawMilesBetween(trips, day, day.add(const Duration(days: 2))), 22.5);
    });

    test('the estimate is the typed number plus calibrated trips since', () {
      final est = estimatedMileage(
        typedMileage: 48250,
        typedAt: day.add(const Duration(days: 1)),
        trips: trips,
        calibration: 1.02,
      );
      expect(est, closeTo(48250 + 19.5 * 1.02, 1e-9));
    });

    test('no trips gives the typed number', () {
      expect(
        estimatedMileage(typedMileage: 100, typedAt: day, trips: const [], calibration: 1),
        100,
      );
    });
  });

  group('calibration', () {
    test('too few GPS miles teaches nothing', () {
      expect(learnCalibration(current: 1, typedMiles: 24, rawMiles: 24), isNull);
    });

    test('a gap over 10 percent is a missed trip, not GPS error', () {
      expect(learnCalibration(current: 1, typedMiles: 120, rawMiles: 100), isNull);
      expect(learnCalibration(current: 1, typedMiles: 85, rawMiles: 100), isNull);
    });

    test('an odometer going backwards teaches nothing', () {
      expect(learnCalibration(current: 1, typedMiles: -5, rawMiles: 100), isNull);
    });

    test('GPS reading low moves the factor up, by weight', () {
      // 300 typed over 297 GPS miles: ratio 1.0101. Weight 0.297.
      final f = learnCalibration(current: 1, typedMiles: 300, rawMiles: 297)!;
      expect(f, closeTo(1 + 0.010101 * 0.297, 1e-5));
    });

    test('a long stretch gets at most half the weight', () {
      final f = learnCalibration(current: 1, typedMiles: 2040, rawMiles: 2000)!;
      expect(f, closeTo(1.01, 1e-9));
    });

    test('the factor never leaves 0.95 to 1.05', () {
      var f = 1.0;
      for (var i = 0; i < 20; i++) {
        f = learnCalibration(current: f, typedMiles: 1090, rawMiles: 1000)!;
      }
      expect(f, maxCalibration);
      for (var i = 0; i < 40; i++) {
        f = learnCalibration(current: f, typedMiles: 920, rawMiles: 1000)!;
      }
      expect(f, minCalibration);
    });

    test('says it in words', () {
      expect(calibrationText(1, learned: false), startsWith('Not calibrated yet'));
      expect(calibrationText(1.0001, learned: true), 'GPS matches your odometer');
      expect(calibrationText(1.004, learned: true), 'GPS reads about 0.4% low, corrected');
      expect(calibrationText(0.988, learned: true), 'GPS reads about 1.2% high, corrected');
    });
  });
}
