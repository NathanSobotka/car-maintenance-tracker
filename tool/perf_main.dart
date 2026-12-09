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
import 'package:flutter/widgets.dart';

class _QuietNotifier implements ReminderNotifier {
  @override
  Future<String?> init({required void Function(String payload) onTap}) async =>
      null;
  @override
  Future<bool> areEnabled() async => true;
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
