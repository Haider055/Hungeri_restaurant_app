// services/storage_service.dart
import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_constants.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  final _secure = const FlutterSecureStorage();
  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> setToken(String t) =>
      _secure.write(key: AppConstants.tokenKey, value: t);
  Future<String?> getToken() => _secure.read(key: AppConstants.tokenKey);
  Future<void> deleteToken() => _secure.delete(key: AppConstants.tokenKey);

  Future<void> setUser(Map<String, dynamic> user) =>
      _secure.write(key: AppConstants.userKey, value: jsonEncode(user));

  Future<Map<String, dynamic>?> getUser() async {
    final raw = await _secure.read(key: AppConstants.userKey);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  /// The FCM token the server last accepted (on login or /vendor/devices).
  String? get registeredFcmToken => _prefs.getString('registered_fcm_token');

  Future<void> setRegisteredFcmToken(String token) =>
      _prefs.setString('registered_fcm_token', token);

  /// The application sent from this phone, to show how it is going.
  String? get registrationId => _prefs.getString('registration_id');

  Future<void> setRegistrationId(String? id) => id == null
      ? _prefs.remove('registration_id')
      : _prefs.setString('registration_id', id);

  static const _deviceIdKey = 'device_id';

  /// A random id made once per install, sent as `device_id` on login. It
  /// survives logout, so the server sees the same phone each time.
  Future<String> deviceId() async {
    final existing = _prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = _uuidV4();
    await _prefs.setString(_deviceIdKey, id);
    return id;
  }

  static String _uuidV4() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40; // version 4
    b[8] = (b[8] & 0x3f) | 0x80; // variant
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }

  /// Sign-out: wipes the session but keeps the install's device id.
  Future<void> clearAll() async {
    final deviceId = _prefs.getString(_deviceIdKey);
    await _secure.deleteAll();
    await _prefs.clear();
    if (deviceId != null) await _prefs.setString(_deviceIdKey, deviceId);
  }
}
