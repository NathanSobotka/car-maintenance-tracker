import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Where backups come from and go to: Android's own save and open screens,
/// so the user can pick Google Drive (or any folder). An interface so tests
/// can stand in for the pickers.
abstract class BackupFiles {
  const BackupFiles();

  /// The app's documents folder (receipts/ and car_photos/ live here).
  Future<Directory> docs();

  /// A scratch folder for building and unpacking backups.
  Future<Directory> temp();

  /// Opens the save screen for [file]. True when the user saved it.
  Future<bool> save(File file, String fileName);

  /// Opens the file picker and copies the chosen file into [into]. Null when
  /// the user backs out.
  Future<File?> pick(Directory into);
}

class DeviceBackupFiles extends BackupFiles {
  const DeviceBackupFiles();

  @override
  Future<Directory> docs() => getApplicationDocumentsDirectory();

  @override
  Future<Directory> temp() async {
    final d = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}backup');
    return d.create(recursive: true);
  }

  @override
  Future<bool> save(File file, String fileName) async {
    final Uri? uri;
    if (FilePicker.supportsSaveFileFromStream) {
      uri = await FilePicker.saveFileFromStream(
        fileName: fileName,
        data: file.openRead().map((c) => c is Uint8List ? c : Uint8List.fromList(c)),
        mimeType: 'application/zip',
      );
    } else {
      uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: await file.readAsBytes(),
        mimeType: 'application/zip',
      );
    }
    return uri != null;
  }

  @override
  Future<File?> pick(Directory into) async {
    final picked = await FilePicker.pickFiles();
    if (picked.isEmpty) return null;
    final out = File('${into.path}${Platform.pathSeparator}picked_backup.zip');
    final sink = out.openWrite();
    await sink.addStream(picked.first.readAsByteStream());
    await sink.close();
    return out;
  }
}
