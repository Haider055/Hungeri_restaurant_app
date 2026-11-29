import '../utils/Commons.dart';
import 'storage_service.dart';

/// Identifies this phone to the backend on login.
class DeviceIdentity {
  DeviceIdentity._();

  /// Random id made once per install; kept through logout.
  static Future<String> id() => StorageService.instance.deviceId();

  /// "samsung SM-A546E" on Android, the device's name on iOS.
  static Future<String> name() => Commons.getDeviceName();
}
