import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

enum ReceiptSource { camera, gallery }

/// Takes or picks a receipt photo and keeps it in the app's own folder.
/// An interface so tests can stand in for the camera and gallery.
abstract class ReceiptStorage {
  /// Opens the camera or gallery. Returns the saved file's path, or null when
  /// the user backs out.
  Future<String?> pickAndSave(ReceiptSource source);

  /// Deletes saved photo files. Missing files are ignored.
  Future<void> deleteFiles(Iterable<String> paths);
}

/// The real thing, for the phone.
class DeviceReceiptStorage implements ReceiptStorage {
  DeviceReceiptStorage({this.folderName = 'receipts', this.maxSide = 1600});

  /// The folder under the app's documents, also used in backups.
  final String folderName;

  /// The longest side of a saved photo. A receipt stays readable at 1600
  /// and does not take much space. Glovebox papers keep more detail.
  final double maxSide;
  static const int quality = 85;

  final ImagePicker _picker = ImagePicker();

  @override
  Future<String?> pickAndSave(ReceiptSource source) async {
    // The picker shrinks and recompresses natively, off the Dart isolate.
    final picked = await _picker.pickImage(
      source: source == ReceiptSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: quality,
    );
    if (picked == null) return null;

    final docs = await getApplicationDocumentsDirectory();
    final folder = Directory('${docs.path}${Platform.pathSeparator}$folderName');
    await folder.create(recursive: true);

    final dot = picked.path.lastIndexOf('.');
    final ext = dot == -1 ? '.jpg' : picked.path.substring(dot);
    final name = '${folderName}_${DateTime.now().microsecondsSinceEpoch}$ext';
    final saved = await File(picked.path).copy(
      '${folder.path}${Platform.pathSeparator}$name',
    );

    // The picker's copy lives in the cache. Remove it so photos are not kept
    // twice.
    try {
      await File(picked.path).delete();
    } on FileSystemException {
      // The cache is cleared by Android anyway.
    }
    return saved.path;
  }

  @override
  Future<void> deleteFiles(Iterable<String> paths) async {
    for (final path in paths) {
      try {
        await File(path).delete();
      } on FileSystemException {
        // Already gone.
      }
    }
  }
}
