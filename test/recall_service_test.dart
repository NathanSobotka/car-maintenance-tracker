import 'dart:convert';

import 'package:car_vitals/data/database.dart';
import 'package:car_vitals/features/garage/garage_repository.dart';
import 'package:car_vitals/services/nhtsa_service.dart';
import 'package:car_vitals/services/recall_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> row(String number, String date, {String component = 'SEATS', bool parkIt = false}) => {
      'Manufacturer': 'Nissan',
      'NHTSACampaignNumber': number,
      'parkIt': parkIt,
      'ReportReceivedDate': date,
      'Component': component,
      'Summary': 's',
      'Consequence': 'c',
      'Remedy': 'r',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late int car;
  late RecallTarget target;
  var now = DateTime(2026, 12, 9, 10);
  var calls = 0;
  late List<Map<String, dynamic>> served;
  int status = 200;

  RecallService service() => RecallService(
        db,
        NhtsaService(
          client: MockClient((_) async {
            calls++;
            return http.Response(jsonEncode({'results': served}), status);
          }),
        ),
        clock: () => now,
      );

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    car = await db.addVehicle(VehiclesCompanion.insert(nickname: 'Rogue', year: 2016));
    target = RecallTarget(vehicleId: car, name: 'Rogue', make: 'Nissan', model: 'Rogue', year: 2016);
    now = DateTime(2026, 12, 9, 10);
    calls = 0;
    status = 200;
    served = [row('16V244000', '26/04/2016'), row('17V716000', '14/11/2017')];
  });
  tearDown(() => db.close());

  test('the first check saves every recall as new and notes the time', () async {
    final check = await service().check(target);
    expect(check.ok, isTrue);
    expect(check.added, hasLength(2));
    expect((await db.allRecalls()).every((r) => r.status == 'new'), isTrue);
    expect(await db.setting(SettingKeys.recallChecked(car)), now.toIso8601String());
  });

  test('a second check only reports recalls it has not seen', () async {
    await service().check(target);
    served = [...served, row('23V093000', '16/02/2023')];
    final again = await service().check(target);
    expect(again.added.map((r) => r.campaignNumber), ['23V093000']);
    expect(await db.allRecalls(), hasLength(3));
  });

  test('a failed check keeps the saved list and the old check time', () async {
    await service().check(target);
    final firstCheck = await db.setting(SettingKeys.recallChecked(car));
    now = now.add(const Duration(days: 3));
    status = 500;
    final failed = await service().check(target);
    expect(failed.ok, isFalse);
    expect(failed.failure, contains('500'));
    expect(failed.added, isEmpty);
    expect(await db.allRecalls(), hasLength(2));
    expect(await db.setting(SettingKeys.recallChecked(car)), firstCheck);
  });

  test('checkDue skips a car checked within a day, then asks again later', () async {
    final s = service();
    expect(await s.checkDue([target]), hasLength(1));
    expect(calls, 1);

    now = now.add(const Duration(hours: 23));
    expect(await s.checkDue([target]), isEmpty);
    expect(calls, 1);

    now = now.add(const Duration(hours: 2));
    expect(await s.checkDue([target]), hasLength(1));
    expect(calls, 2);
  });

  test('a failed car is asked about again on the next open', () async {
    status = 500;
    final s = service();
    expect((await s.checkDue([target])).single.ok, isFalse);
    // No check time was saved, so the next open tries again at once.
    status = 200;
    expect((await s.checkDue([target])).single.ok, isTrue);
    expect(calls, 2);
  });

  group('notification text', () {
    RecallCheck checkWith(List<Recall> added) =>
        RecallCheck(target: target, added: added, failure: null);

    Future<List<Recall>> addRecalls(List<RecallsCompanion> rows) =>
        db.mergeRecalls(car, rows);

    test('says nothing when nothing is new', () {
      expect(recallNotification(checkWith(const [])), isNull);
    });

    test('names the one recall', () async {
      final added = await addRecalls([
        RecallsCompanion.insert(
          vehicleId: car,
          campaignNumber: 'A',
          component: const Value('FUEL SYSTEM, GASOLINE'),
        ),
      ]);
      final n = recallNotification(checkWith(added))!;
      expect(n.title, 'New recall for your Rogue');
      expect(n.body, 'Fuel system, gasoline. Tap to read it.');
    });

    test('counts several', () async {
      final added = await addRecalls([
        RecallsCompanion.insert(vehicleId: car, campaignNumber: 'A'),
        RecallsCompanion.insert(vehicleId: car, campaignNumber: 'B'),
      ]);
      expect(recallNotification(checkWith(added))!.title, '2 new recalls for your Rogue');
    });

    test('a do not drive recall says so', () async {
      final added = await addRecalls([
        RecallsCompanion.insert(vehicleId: car, campaignNumber: 'A'),
        RecallsCompanion.insert(vehicleId: car, campaignNumber: 'B', parkIt: const Value(true)),
      ]);
      expect(recallNotification(checkWith(added))!.title, 'Do not drive: recall for your Rogue');
    });
  });
}
