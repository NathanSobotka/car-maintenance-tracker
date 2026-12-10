// Speed test entry point. Not part of the app.
//
//   flutter run --profile -t tool/perf_main.dart
//
// Runs CarVitals on a throwaway in memory database with three cars, one of
// them with 500 service records, and a notifier that does nothing. It never
// touches the phone's real database or its scheduled reminders.
import 'package:car_vitals/app.dart';
import 'package:car_vitals/data/database.dart';
import 'package:car_vitals/logic/reminder_engine.dart';
import 'package:car_vitals/notifications/reminder_notifier.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

class _QuietNotifier implements ReminderNotifier {
  @override
  Future<String?> init({required void Function(String payload) onTap}) async =>
      null;
  @override
  Future<bool> areEnabled() async => true;
  @override
  Future<void> showRecallAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {}
  @override
  Future<void> showServiceAlert({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> apply(List<PlannedNotification> plan) async {}
  @override
  Future<void> scheduleTest(Duration delay) async {}
}

const _types = [
  'Oil change',
  'Tire rotation',
  'Engine air filter',
  'Cabin air filter',
  'Brake fluid',
  'Coolant',
  'Wiper blades',
];

/// Logs Flutter's own frame times, a line per burst of frames, as "PERF ...".
/// Read them with: adb logcat -s flutter
/// A frame is "slow" when build or raster alone is over the budget (8.3 ms at
/// 120 Hz, 16.7 ms at 60 Hz), or the two together overrun it.
void _watchFrames() {
  final frames = <FrameTiming>[];
  Timer? flush;
  void report() {
    if (frames.isEmpty) return;
    List<double> ms(Duration Function(FrameTiming) f) =>
        (frames.map((t) => f(t).inMicroseconds / 1000).toList()..sort());
    double pct(List<double> v, double p) =>
        v[((v.length - 1) * p).round()];
    final build = ms((t) => t.buildDuration);
    final raster = ms((t) => t.rasterDuration);
    final total = ms((t) => t.totalSpan);
    int over(List<double> v, double budget) => v.where((x) => x > budget).length;
    debugPrint(
      'PERF frames=${frames.length} '
      'build p50=${pct(build, .5).toStringAsFixed(1)} p90=${pct(build, .9).toStringAsFixed(1)} max=${build.last.toStringAsFixed(1)} | '
      'raster p50=${pct(raster, .5).toStringAsFixed(1)} p90=${pct(raster, .9).toStringAsFixed(1)} max=${raster.last.toStringAsFixed(1)} | '
      'total p99=${pct(total, .99).toStringAsFixed(1)} | '
      'build>8.3=${over(build, 8.3)} raster>8.3=${over(raster, 8.3)} '
      'build>16.7=${over(build, 16.7)} raster>16.7=${over(raster, 16.7)} total>16.7=${over(total, 16.7)}',
    );
    frames.clear();
  }

  SchedulerBinding.instance.addTimingsCallback((timings) {
    frames.addAll(timings);
    flush?.cancel();
    // A burst ends when frames stop for a moment.
    flush = Timer(const Duration(milliseconds: 600), report);
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _watchFrames();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final names = ['2016 Nissan Rogue SV', '2022 Honda Civic Sport', '2019 Ford F-150 XLT'];
  for (var c = 0; c < names.length; c++) {
    final id = await db.addVehicle(
      VehiclesCompanion.insert(
        nickname: names[c],
        year: 2016 + c,
        currentMileage: Value(105000 + c * 20000),
      ),
    );
    // The first car gets 500 records, the others a handful.
    final count = c == 0 ? 500 : 8;
    await db.batch((b) {
      b.insertAll(db.serviceRecords, [
        for (var i = 0; i < count; i++)
          ServiceRecordsCompanion.insert(
            vehicleId: id,
            type: _types[i % _types.length],
            serviceDate: DateTime(2026, 12, 1).subtract(Duration(days: i * 6)),
            mileage: 105000 + c * 20000 - i * 60,
            cost: Value(20.0 + (i % 9) * 11),
            notes: Value(i % 4 == 0 ? 'Note for record $i' : null),
          ),
      ]);
    });
    await db.recordMileage(id, 105000 + c * 20000);
  }
  runApp(CarVitalsApp(db: db, notifier: _QuietNotifier()));
}
