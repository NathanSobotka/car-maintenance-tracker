import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

enum CarPhotoSource { camera, gallery }

/// Picking, cropping, cutting out and storing a car's photo. An interface so
/// tests can stand in for the camera, the cropper and the native cutout.
abstract class CarPhotoService {
  /// Opens the camera or gallery. Returns a temporary file, or null when the
  /// user backs out.
  Future<String?> pick(CarPhotoSource source);

  /// Opens the crop screen. Returns the cropped file, or null when cancelled.
  Future<String?> crop(String path, {required String title});

  /// Whether the picture already has a see through background (for example a
  /// cutout made with Samsung's Gallery), so the cutout step can be skipped.
  Future<bool> alreadyCutout(String path);

  /// Removes the background into [output]. Returns null on success, or a
  /// message a person can act on.
  Future<String?> cutout(String input, String output);

  /// Trims see through borders and shrinks so the longest side is at most
  /// [maxSide]. Returns null on success or a message.
  Future<String?> shrink(String input, String output, {required int maxSide});

  /// A new file path in the app's car photo folder. The folder is created.
  Future<String> newPath(int vehicleId, String kind, String extension);

  /// Copies [path] into the car photo folder and returns the new path.
  Future<String> keep(int vehicleId, String kind, String path);

  /// Deletes files. Missing files are ignored.
  Future<void> deleteFiles(Iterable<String> paths);
}

/// The real thing, for the phone. The cutout runs on the phone with Google's
/// ML Kit (no key, the photo never leaves the phone).
class DeviceCarPhotoService implements CarPhotoService {
  static const _channel = MethodChannel('car_vitals/tracking');
  final ImagePicker _picker = ImagePicker();

  /// Photos are kept at this size on the longest side.
  static const int keepSide = 1600;

  @override
  Future<String?> pick(CarPhotoSource source) async {
    final picked = await _picker.pickImage(
      source: source == CarPhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 92,
    );
    return picked?.path;
  }

  @override
  Future<String?> crop(String path, {required String title}) async {
    final cropped = await ImageCropper().cropImage(
      sourcePath: path,
      maxWidth: keepSide,
      maxHeight: keepSide,
      compressQuality: 92,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: title,
          lockAspectRatio: false,
          hideBottomControls: false,
        ),
      ],
    );
    return cropped?.path;
  }

  @override
  Future<bool> alreadyCutout(String path) async {
    if (!path.toLowerCase().endsWith('.png')) return false;
    final r = await _channel.invokeMapMethod<String, Object?>(
      'photoAnalyze',
      {'path': path},
    );
    return r?['alreadyCutout'] == true;
  }

  @override
  Future<String?> cutout(String input, String output) =>
      _channel.invokeMethod<String>('photoCutout', {
        'input': input,
        'output': output,
      });

  @override
  Future<String?> shrink(String input, String output, {required int maxSide}) =>
      _channel.invokeMethod<String>('photoShrink', {
        'input': input,
        'output': output,
        'maxSide': maxSide,
      });

  Future<Directory> _folder() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}car_photos');
    await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<String> newPath(int vehicleId, String kind, String extension) async {
    final dir = await _folder();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return '${dir.path}${Platform.pathSeparator}car_${vehicleId}_${stamp}_$kind.$extension';
  }

  @override
  Future<String> keep(int vehicleId, String kind, String path) async {
    final dot = path.lastIndexOf('.');
    final ext = dot == -1 ? 'jpg' : path.substring(dot + 1);
    final to = await newPath(vehicleId, kind, ext);
    await File(path).copy(to);
    return to;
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
