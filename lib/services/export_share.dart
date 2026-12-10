import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands an exported file to Android's share sheet (Drive, email, a printer
/// app and so on). An interface so tests can stand in.
abstract class ExportShare {
  const ExportShare();

  Future<Directory> temp();

  Future<void> share(File file, String mimeType);
}

class DeviceExportShare extends ExportShare {
  const DeviceExportShare();

  @override
  Future<Directory> temp() async {
    final d = Directory(
        '${(await getTemporaryDirectory()).path}${Platform.pathSeparator}export');
    return d.create(recursive: true);
  }

  @override
  Future<void> share(File file, String mimeType) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: mimeType)]),
    );
  }
}
