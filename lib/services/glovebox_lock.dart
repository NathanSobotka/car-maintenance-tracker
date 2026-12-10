import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// The lock on the Glovebox: the phone's own fingerprint, face, PIN, pattern
/// or password. The app never sees or stores any of them. An interface so
/// tests can stand in.
abstract class GloveboxLock {
  const GloveboxLock();

  /// Whether the phone has a screen lock to check against.
  Future<bool> available();

  /// Shows Android's unlock prompt. True when the user passed it.
  Future<bool> unlock();

  /// While on, the screen is kept out of screenshots and the recent apps list.
  Future<void> setSecure(bool on);
}

class DeviceGloveboxLock extends GloveboxLock {
  const DeviceGloveboxLock();

  static const _channel = MethodChannel('car_vitals/tracking');

  @override
  Future<bool> available() => LocalAuthentication().isDeviceSupported();

  @override
  Future<bool> unlock() async {
    try {
      return await LocalAuthentication().authenticate(
        localizedReason: 'Unlock your Glovebox',
        persistAcrossBackgrounding: true,
      );
    } catch (e) {
      // Cancelled, locked out, and so on: stays locked.
      debugPrint('CarVitals: unlock did not pass: $e');
      return false;
    }
  }

  @override
  Future<void> setSecure(bool on) async {
    try {
      await _channel.invokeMethod<void>('setSecure', {'on': on});
    } catch (e) {
      debugPrint('CarVitals: could not change screen security: $e');
    }
  }
}
