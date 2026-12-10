import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'database.dart';

/// One backup file: a zip holding
///   manifest.json      what this is, when it was made, the schema version
///   database.sqlite    a consistent copy of the whole database
///   receipts/...       receipt photos
///   car_photos/...     car photos (original, cutout, widget copy)
///   glovebox/...       photos of registration, insurance cards and so on
///
/// Settings live in the database, so they come along. Things that belong to
/// this phone only are left out: home screen widget placements (Android gives
/// new ids after a reinstall) and a drive in progress.
///
/// A restore checks everything before it changes anything: the manifest, that
/// the database opens and upgrades to this app's schema, and that every file
/// unpacks. Then the data is replaced in one database transaction, and the
/// photo folders are swapped afterwards.
class BackupService {
  BackupService({required this.db, required this.docs, required this.temp});

  final AppDatabase db;

  /// The app's documents folder, holding receipts/ and car_photos/.
  final Directory docs;

  /// A scratch folder for building and unpacking backups.
  final Directory temp;

  static const formatVersion = 1;
  static const appName = 'CarVitals';
  static const lastBackupKey = 'backup.lastAt';
  static const folders = ['receipts', 'car_photos', 'glovebox'];

  /// Writes a backup zip into [temp] and returns it. The caller hands it to
  /// the file picker and deletes it afterwards.
  Future<File> create({DateTime? now}) async {
    final stamp = now ?? DateTime.now();
    final work = await _freshDir('backup_${stamp.microsecondsSinceEpoch}');
    final dbCopy = '${work.path}${Platform.pathSeparator}database.sqlite';
    // VACUUM INTO writes a clean, consistent copy even while the app runs.
    await db.customStatement('VACUUM INTO ?', [dbCopy]);

    final manifest = BackupManifest(
      app: appName,
      format: formatVersion,
      schemaVersion: db.schemaVersion,
      createdAt: stamp,
      vehicles: await _count('vehicles'),
      serviceRecords: await _count('service_records'),
      photos: await _photoFileCount(),
    );
    final manifestPath = '${work.path}${Platform.pathSeparator}manifest.json';
    await File(manifestPath).writeAsString(jsonEncode(manifest.toJson()));

    final zipPath =
        '${temp.path}${Platform.pathSeparator}${fileNameFor(stamp)}';
    final docsPath = docs.path;
    // Zipping photos is slow: keep it off the main isolate.
    await Isolate.run(() {
      final enc = ZipFileEncoder()..create(zipPath);
      enc.addFileSync(File(manifestPath), 'manifest.json');
      enc.addFileSync(File(dbCopy), 'database.sqlite');
      for (final f in folders) {
        final dir = Directory('$docsPath${Platform.pathSeparator}$f');
        if (!dir.existsSync()) continue;
        for (final e in dir.listSync()) {
          if (e is File) enc.addFileSync(e, '$f/${_baseName(e.path)}');
        }
      }
      enc.closeSync();
    });
    await work.delete(recursive: true);
    return File(zipPath);
  }

  /// "CarVitals backup 2026-12-09 1430.zip"
  static String fileNameFor(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '$appName backup ${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}${two(t.minute)}.zip';
  }

  /// Saves the time of a successful backup, for Settings.
  Future<void> markBackedUp(DateTime when) =>
      db.setSetting(lastBackupKey, when.toIso8601String());

  Future<DateTime?> lastBackup() async {
    final v = await db.setting(lastBackupKey);
    return v == null ? null : DateTime.tryParse(v);
  }

  /// Unpacks and checks a backup without changing anything. Throws a
  /// [BackupException] with a message for the user when it is not usable.
  Future<StagedBackup> stage(File zip) async {
    final work = await _freshDir('restore_${DateTime.now().microsecondsSinceEpoch}');
    try {
      final zipPath = zip.path;
      final workPath = work.path;
      final problem = await Isolate.run(() => _unpack(zipPath, workPath));
      if (problem != null) throw BackupException(problem);

      final manifestFile = File('$workPath${Platform.pathSeparator}manifest.json');
      final dbFile = File('$workPath${Platform.pathSeparator}database.sqlite');
      if (!manifestFile.existsSync() || !dbFile.existsSync()) {
        throw const BackupException('This is not a CarVitals backup.');
      }
      final BackupManifest manifest;
      try {
        manifest = BackupManifest.fromJson(
            jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>);
      } catch (_) {
        throw const BackupException('This is not a CarVitals backup.');
      }
      if (manifest.app != appName) {
        throw const BackupException('This is not a CarVitals backup.');
      }
      if (manifest.format > formatVersion ||
          manifest.schemaVersion > db.schemaVersion) {
        throw const BackupException(
            'This backup was made by a newer version of CarVitals. Update the app first.');
      }
      if (manifest.schemaVersion < 1) {
        throw const BackupException('This backup is damaged.');
      }

      // Open the copy on its own and let the normal migrations bring an older
      // backup up to this app's schema. A file that is not a database, or is
      // empty, stops here.
      var userVersion = -1;
      final copy = AppDatabase.forTesting(NativeDatabase(dbFile, setup: (raw) {
        userVersion = raw.userVersion;
      }));
      try {
        await copy.customSelect('SELECT 1').get();
        if (userVersion < 1) {
          throw const BackupException('This backup is damaged.');
        }
        final cars = await copy
            .customSelect('SELECT COUNT(*) AS c FROM vehicles')
            .getSingle();
        if (cars.read<int>('c') != manifest.vehicles) {
          throw const BackupException('This backup is damaged.');
        }
      } on BackupException {
        rethrow;
      } catch (_) {
        throw const BackupException('This backup is damaged.');
      } finally {
        await copy.close();
      }
      return StagedBackup._(manifest, work);
    } catch (_) {
      if (work.existsSync()) await work.delete(recursive: true);
      rethrow;
    }
  }

  /// Replaces everything on this phone with a staged backup. The database
  /// part is one transaction: if it fails, nothing has changed.
  Future<void> restore(StagedBackup staged) async {
    final dbPath = '${staged._dir.path}${Platform.pathSeparator}database.sqlite';
    final tables = (await db
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'table' "
                "AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'android_%'")
            .get())
        .map((r) => r.read<String>('name'))
        .toList();

    await db.customStatement('ATTACH DATABASE ? AS b', [dbPath]);
    try {
      // Foreign keys cannot be switched inside a transaction. Off while
      // copying, so the table order does not matter.
      await db.customStatement('PRAGMA foreign_keys = OFF');
      await db.transaction(() async {
        for (final t in tables) {
          final cols = (await db.customSelect('PRAGMA main.table_info("$t")').get())
              .map((r) => '"${r.read<String>('name')}"')
              .join(', ');
          await db.customStatement('DELETE FROM main."$t"');
          await db.customStatement(
              'INSERT INTO main."$t" ($cols) SELECT $cols FROM b."$t"');
        }
        await _repointPhotos();
        final bad = await db.customSelect('PRAGMA foreign_key_check').get();
        if (bad.isNotEmpty) {
          throw const BackupException('This backup is damaged.');
        }
      });
    } finally {
      await db.customStatement('PRAGMA foreign_keys = ON');
      await db.customStatement('DETACH DATABASE b');
    }
    db.notifyUpdates({for (final t in db.allTables) TableUpdate.onTable(t)});

    // The data is in. Swap the photo folders: the old ones are moved aside
    // first and only deleted once the new ones are in place.
    for (final f in folders) {
      final target = Directory('${docs.path}${Platform.pathSeparator}$f');
      final incoming = Directory('${staged._dir.path}${Platform.pathSeparator}$f');
      final aside = Directory('${target.path}_old');
      if (aside.existsSync()) await aside.delete(recursive: true);
      if (target.existsSync()) await target.rename(aside.path);
      if (incoming.existsSync()) {
        await _move(incoming, target);
      } else {
        await target.create(recursive: true);
      }
      if (aside.existsSync()) await aside.delete(recursive: true);
    }
    await markBackedUp(staged.manifest.createdAt);
    await staged.discard();
  }

  /// Photo paths in the backup point at the old phone's folders. Point them
  /// at this install's folders, by file name.
  Future<void> _repointPhotos() async {
    String at(String folder, String path) =>
        '${docs.path}${Platform.pathSeparator}$folder${Platform.pathSeparator}${_baseName(path)}';

    final receipts =
        await db.customSelect('SELECT id, file_path FROM receipt_photos').get();
    for (final r in receipts) {
      await db.customStatement('UPDATE receipt_photos SET file_path = ? WHERE id = ?',
          [at('receipts', r.read<String>('file_path')), r.read<int>('id')]);
    }
    final papers =
        await db.customSelect('SELECT id, file_path FROM glovebox_items').get();
    for (final r in papers) {
      await db.customStatement('UPDATE glovebox_items SET file_path = ? WHERE id = ?',
          [at('glovebox', r.read<String>('file_path')), r.read<int>('id')]);
    }
    const cols = ['photo_original_path', 'photo_cutout_path', 'photo_widget_path'];
    final cars = await db
        .customSelect('SELECT id, ${cols.join(', ')} FROM vehicles')
        .get();
    for (final c in cars) {
      for (final col in cols) {
        final p = c.readNullable<String>(col);
        if (p == null) continue;
        await db.customStatement('UPDATE vehicles SET $col = ? WHERE id = ?',
            [at('car_photos', p), c.read<int>('id')]);
      }
    }
  }

  Future<int> _count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS c FROM $table').getSingle())
          .read<int>('c');

  Future<int> _photoFileCount() async {
    var n = 0;
    for (final f in folders) {
      final dir = Directory('${docs.path}${Platform.pathSeparator}$f');
      if (dir.existsSync()) n += dir.listSync().whereType<File>().length;
    }
    return n;
  }

  Future<Directory> _freshDir(String name) async {
    final d = Directory('${temp.path}${Platform.pathSeparator}$name');
    if (d.existsSync()) await d.delete(recursive: true);
    return d.create(recursive: true);
  }

  static Future<void> _move(Directory from, Directory to) async {
    try {
      await from.rename(to.path);
    } on FileSystemException {
      // Different storage: copy instead.
      await to.create(recursive: true);
      for (final e in from.listSync().whereType<File>()) {
        await e.copy('${to.path}${Platform.pathSeparator}${_baseName(e.path)}');
      }
      await from.delete(recursive: true);
    }
  }
}

/// Unpacks only the entries a backup may hold, refusing anything else
/// (including "../" tricks). Returns a message when the file is unusable.
String? _unpack(String zipPath, String outPath) {
  InputFileStream? input;
  try {
    input = InputFileStream(zipPath);
    final archive = ZipDecoder().decodeStream(input);
    for (final entry in archive) {
      if (!entry.isFile) continue;
      final name = entry.name.replaceAll('\\', '/');
      final parts = name.split('/');
      final ok = (parts.length == 1 &&
              (name == 'manifest.json' || name == 'database.sqlite')) ||
          (parts.length == 2 &&
              BackupService.folders.contains(parts[0]) &&
              parts[1].isNotEmpty &&
              parts[1] != '.' &&
              parts[1] != '..');
      if (!ok) continue;
      final dir = Directory(parts.length == 2
          ? '$outPath${Platform.pathSeparator}${parts[0]}'
          : outPath);
      dir.createSync(recursive: true);
      final out = OutputFileStream('${dir.path}${Platform.pathSeparator}${parts.last}');
      entry.writeContent(out);
      out.closeSync();
    }
    return null;
  } catch (_) {
    return 'This file could not be opened. Pick a CarVitals backup (.zip).';
  } finally {
    input?.closeSync();
  }
}

String _baseName(String path) {
  final i = path.replaceAll('\\', '/').lastIndexOf('/');
  return i == -1 ? path : path.substring(i + 1);
}

class BackupManifest {
  const BackupManifest({
    required this.app,
    required this.format,
    required this.schemaVersion,
    required this.createdAt,
    required this.vehicles,
    required this.serviceRecords,
    required this.photos,
  });

  final String app;
  final int format;
  final int schemaVersion;
  final DateTime createdAt;
  final int vehicles;
  final int serviceRecords;
  final int photos;

  Map<String, dynamic> toJson() => {
        'app': app,
        'format': format,
        'schemaVersion': schemaVersion,
        'createdAt': createdAt.toIso8601String(),
        'vehicles': vehicles,
        'serviceRecords': serviceRecords,
        'photos': photos,
      };

  factory BackupManifest.fromJson(Map<String, dynamic> j) => BackupManifest(
        app: j['app'] as String,
        format: j['format'] as int,
        schemaVersion: j['schemaVersion'] as int,
        createdAt: DateTime.parse(j['createdAt'] as String),
        vehicles: j['vehicles'] as int,
        serviceRecords: j['serviceRecords'] as int,
        photos: j['photos'] as int,
      );
}

/// A backup that has been unpacked and checked, waiting for the user to
/// confirm. Call [discard] if they cancel.
class StagedBackup {
  StagedBackup._(this.manifest, this._dir);

  final BackupManifest manifest;
  final Directory _dir;

  Future<void> discard() async {
    if (_dir.existsSync()) await _dir.delete(recursive: true);
  }
}

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}
