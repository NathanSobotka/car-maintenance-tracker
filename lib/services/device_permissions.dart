import 'package:permission_handler/permission_handler.dart';

import 'tracking.dart';

/// [TrackingPermissions] on the phone, through permission_handler.
class DeviceTrackingPermissions implements TrackingPermissions {
  @override
  Future<Map<TrackingNeed, bool>> status() async => {
        TrackingNeed.bluetooth: await Permission.bluetoothConnect.isGranted,
        TrackingNeed.locationAlways: await Permission.locationAlways.isGranted,
        TrackingNeed.battery: await Permission.ignoreBatteryOptimizations.isGranted,
        TrackingNeed.notifications: await Permission.notification.isGranted,
      };

  @override
  Future<bool> request(TrackingNeed need) async {
    switch (need) {
      case TrackingNeed.bluetooth:
        return (await Permission.bluetoothConnect.request()).isGranted;
      case TrackingNeed.locationAlways:
        // Android asks for "while in use" first. "All the time" is a second
        // step that opens the app's location settings page.
        if (!await Permission.locationWhenInUse.isGranted) {
          if (!(await Permission.locationWhenInUse.request()).isGranted) return false;
        }
        final always = await Permission.locationAlways.request();
        if (always.isPermanentlyDenied) await openAppSettings();
        return always.isGranted;
      case TrackingNeed.battery:
        return (await Permission.ignoreBatteryOptimizations.request()).isGranted;
      case TrackingNeed.notifications:
        final status = await Permission.notification.request();
        if (status.isPermanentlyDenied) await openAppSettings();
        return status.isGranted;
    }
  }
}
