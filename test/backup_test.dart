import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:car_vitals/data/backup.dart';
import 'package:car_vitals/data/database.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late Directory docs;
  late Directory temp;
  late AppDatabase db;
  late BackupService backup;

  String sep(String a, String b) => '$a${Platform.pathSeparator}$b';

  Future<String> photo(String folder, String name, String content) async {
    final dir = Directory(sep(docs.path, folder))..createSync(recursive: true);
    final f = File(sep(dir.path, name));
    await f.writeAsString(content);
    return f.path;
  }

  setUp(() async {
    root = Directory.systemTemp.createTempSync('cv_backup_');
    docs = Directory(sep(root.path, 'docs'))..createSync();
    temp = Directory(sep(root.path, 'tmp'))..createSync();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    backup = BackupService(db: db, docs: docs, temp: temp);
  });

  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  /// Two cars, a service with a receipt, a car photo, a reading, a setting.
  Future<void> fill() async {
    final rogue = await db.addVehicle(VehiclesCompanion.insert(
        nickname: 'Rogue', year: 2016, currentMileage: const Value(105000)));
    await db.addVehicle(VehiclesCompanion.insert(
        nickname: 'Mazda', year: 2019, currentMileage: const Value(40000)));
    final receipt = await photo('receipts', 'r1.jpg', 'receipt bytes');
    await db.addServiceRecord(
      vehicleId: rogue,
      type: 'Oil change',
      serviceDate: DateTime(2026, 11, 1),
      mileage: 104000,
      cost: 59.99,
      photoPaths: [receipt],
    );
    final carPic = await photo('car_photos', 'car_1_cutout.png', 'png bytes');
    await db.customStatement(
        'UPDATE vehicles SET photo_cutout_path = ? WHERE id = ?', [carPic, rogue]);
    final paper = await photo('glovebox', 'reg.jpg', 'registration scan');
    await db.addGloveboxItem(vehicleId: rogue, title: 'Registration', filePath: paper, expiresOn: DateTime(2027, 3, 15));
    await db.recordMileage(rogue, 105200, readAt: DateTime(2026, 12, 1));
    await db.setSetting('theme', 'dark');
  }

  Future<Map<String, Object?>> snapshot() async {
    Future<List<Map<String, Object?>>> rows(String sql) async =>
        (await db.customSelect(sql).get()).map((r) => r.data).toList();
    return {
      'vehicles': await rows(
          'SELECT id, nickname, year, current_mileage FROM vehicles ORDER BY id'),
      'services': await rows(
          'SELECT id, vehicle_id, type, mileage, cost FROM service_records ORDER BY id'),
      'readings': await rows(
          'SELECT vehicle_id, mileage FROM mileage_readings ORDER BY id'),
      'theme': await db.setting('theme'),
    };
  }

  test('a backup restores everything exactly, photos included', () async {
    await fill();
    final before = await snapshot();
    final zip = await backup.create(now: DateTime(2026, 12, 9, 14, 30));
    expect(zip.path, endsWith('CarVitals backup 2026-12-09 1430.zip'));

    // Lose everything: a fresh install with an empty database and no photos.
    await db.close();
    docs.deleteSync(recursive: true);
    docs.createSync();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    backup = BackupService(db: db, docs: docs, temp: temp);
    expect(await db.customSelect('SELECT * FROM vehicles').get(), isEmpty);

    final staged = await backup.stage(zip);
    expect(staged.manifest.vehicles, 2);
    expect(staged.manifest.serviceRecords, 1);
    expect(staged.manifest.photos, 3);
    await backup.restore(staged);

    expect(await snapshot(), before);
    final receipt = (await db.customSelect('SELECT file_path FROM receipt_photos').getSingle())
        .read<String>('file_path');
    expect(receipt, sep(sep(docs.path, 'receipts'), 'r1.jpg'));
    expect(File(receipt).readAsStringSync(), 'receipt bytes');
    final car = (await db.customSelect(
                'SELECT photo_cutout_path FROM vehicles WHERE nickname = ?',
                variables: [Variable('Rogue')])
            .getSingle())
        .read<String>('photo_cutout_path');
    expect(File(car).readAsStringSync(), 'png bytes');
    final saved = (await db.allGloveboxItems()).single;
    expect(saved.expiresOn, DateTime(2027, 3, 15));
    expect(File(saved.filePath).readAsStringSync(), 'registration scan');
    expect(await backup.lastBackup(), DateTime(2026, 12, 9, 14, 30));
  });

  test('restoring replaces what is on the phone, not adds to it', () async {
    await fill();
    final zip = await backup.create();
    await db.addVehicle(VehiclesCompanion.insert(nickname: 'Extra', year: 2020));
    await photo('receipts', 'stray.jpg', 'x');
    await backup.restore(await backup.stage(zip));
    final names = (await db.customSelect('SELECT nickname FROM vehicles').get())
        .map((r) => r.read<String>('nickname'));
    expect(names, unorderedEquals(['Rogue', 'Mazda']));
    expect(File(sep(sep(docs.path, 'receipts'), 'stray.jpg')).existsSync(), isFalse);
    // Cascades still work after the restore: foreign keys are back on.
    await db.customStatement("DELETE FROM vehicles WHERE nickname = 'Rogue'");
    expect(await db.customSelect('SELECT * FROM service_records').get(), isEmpty);
  });

  test('a file that is not a backup is refused and changes nothing', () async {
    await fill();
    final before = await snapshot();
    final junk = File(sep(temp.path, 'junk.zip'))..writeAsStringSync('not a zip');
    await expectLater(backup.stage(junk), throwsA(isA<BackupException>()));

    final other = sep(temp.path, 'other.zip');
    final enc = ZipFileEncoder()..create(other);
    final note = File(sep(temp.path, 'note.txt'))..writeAsStringSync('hi');
    enc.addFileSync(note, 'note.txt');
    enc.closeSync();
    await expectLater(backup.stage(File(other)), throwsA(isA<BackupException>()));
    expect(await snapshot(), before);
  });

  test('a backup from a newer app version is refused', () async {
    await fill();
    final zip = await backup.create();
    final work = Directory(sep(temp.path, 'edit'))..createSync();
    await extractFileToDisk(zip.path, work.path);
    final m = File(sep(work.path, 'manifest.json'));
    final j = jsonDecode(m.readAsStringSync()) as Map<String, dynamic>;
    j['schemaVersion'] = db.schemaVersion + 1;
    m.writeAsStringSync(jsonEncode(j));
    final newer = sep(temp.path, 'newer.zip');
    final enc = ZipFileEncoder()..create(newer);
    enc.addFileSync(m, 'manifest.json');
    enc.addFileSync(File(sep(work.path, 'database.sqlite')), 'database.sqlite');
    enc.closeSync();
    await expectLater(
      backup.stage(File(newer)),
      throwsA(isA<BackupException>().having((e) => e.message, 'message', contains('newer'))),
    );
  });

  test('a damaged database inside the backup is refused', () async {
    final m = File(sep(temp.path, 'manifest.json'))
      ..writeAsStringSync(jsonEncode(BackupManifest(
        app: 'CarVitals',
        format: 1,
        schemaVersion: db.schemaVersion,
        createdAt: DateTime(2026),
        vehicles: 1,
        serviceRecords: 0,
        photos: 0,
      ).toJson()));
    final bad = File(sep(temp.path, 'database.sqlite'))..writeAsStringSync('garbage');
    final zip = sep(temp.path, 'bad.zip');
    final enc = ZipFileEncoder()..create(zip);
    enc.addFileSync(m, 'manifest.json');
    enc.addFileSync(bad, 'database.sqlite');
    enc.closeSync();
    await expectLater(backup.stage(File(zip)), throwsA(isA<BackupException>()));
  });
}
