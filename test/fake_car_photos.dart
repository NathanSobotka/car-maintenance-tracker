import 'package:car_vitals/services/car_photo.dart';

/// Stands in for the camera, cropper and native cutout. Records what was asked.
class FakeCarPhotos implements CarPhotoService {
  /// What the next pick returns. Null means the user backed out.
  String? picked = '/tmp/picked.jpg';
  bool alreadyCut = false;

  /// A message to fail the cutout with, or null to succeed.
  String? cutoutError;

  String? shrinkError;
  final List<String> events = [];
  final List<String> deleted = [];
  int _n = 0;

  @override
  Future<String?> pick(CarPhotoSource source) async {
    events.add('pick ${source.name}');
    return picked;
  }

  @override
  Future<String?> crop(String path, {required String title}) async {
    events.add('crop');
    return '/tmp/cropped.jpg';
  }

  @override
  Future<bool> alreadyCutout(String path) async => alreadyCut;

  @override
  Future<String?> cutout(String input, String output) async {
    events.add('cutout');
    return cutoutError;
  }

  @override
  Future<String?> shrink(String input, String output, {required int maxSide}) async {
    events.add('shrink $maxSide');
    return shrinkError;
  }

  @override
  Future<String> newPath(int vehicleId, String kind, String extension) async =>
      '/photos/car_${vehicleId}_${_n++}_$kind.$extension';

  @override
  Future<String> keep(int vehicleId, String kind, String path) async =>
      '/photos/car_${vehicleId}_${_n++}_$kind.${path.split('.').last}';

  @override
  Future<void> deleteFiles(Iterable<String> paths) async => deleted.addAll(paths);
}
