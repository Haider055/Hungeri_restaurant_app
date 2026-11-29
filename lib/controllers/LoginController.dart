import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/device_identity.dart';
import '../services/push_service.dart';
import '../services/session_service.dart';
import '../services/storage_service.dart';

class LoginController extends GetxController {
  final _api = ApiService.instance;
  final _session = SessionService.instance;
  final _storage = StorageService.instance;
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;
  final RxBool obscure = true.obs;

  Rx<UserModel?> get user => _session.user;

  /// Returns 'done' when signed in; otherwise sets [error].
  Future<String> pleaseLoginUser() async {
    final rawPhone = phoneController.text.trim();
    final password = passwordController.text.trim();
    if (rawPhone.isEmpty || password.isEmpty) {
      error.value = 'Enter your phone number and password.';
      return 'error';
    }
    final phone = normalizePkPhone(rawPhone);
    if (phone == null) {
      error.value = 'Enter a valid mobile number, like 0300 1234567.';
      return 'error';
    }
    if (isLoading.value) return 'busy';

    isLoading.value = true;
    error.value = '';
    try {
      // device_id + token (the FCM token) let the server push new orders to
      // this phone.
      final fcmToken = await PushService.instance.fcmToken();
      print(fcmToken);
      final res = await _api.post(
        '/auth/login',
        {
          'phone': phone,
          'password': password,
          'device_id': await DeviceIdentity.id(),
          'device_name': await DeviceIdentity.name(),
          'device_type': Platform.isAndroid ? "ANDROID" : "IOS",
          if (fcmToken != null) 'token': fcmToken,
        },
        auth: false,
      );

      final data = res is Map ? res['data'] as Map<String, dynamic>? : null;
      final token = data?['token'] as String?;
      if (data == null || token == null || token.isEmpty) {
        error.value = 'Unexpected response. Please try again.';
        return 'error';
      }
      await _storage.setToken(token);

      final status = (data['user'] as Map?)?['status'] as String?;
      if (status != null && status != 'active') {
        return _reject('Your account is not active.', 'inactive');
      }

      // The login answer carries the outlets too, so the dashboard can draw
      // straight away; it refreshes everything from GET /vendor/me.
      final user = UserModel.fromJson({
        ...(data['user'] as Map).cast<String, dynamic>(),
        if (data['outlets'] is List) 'outlets': data['outlets'],
      });
      await _session.saveUser(user);
      // Sent with this login, so startup needn't register it again.
      if (fcmToken != null) await _storage.setRegisteredFcmToken(fcmToken);
      return 'done';
    } on ApiException catch (e) {
      // 422 carries the server's wording: wrong credentials, not active yet,
      // or too many attempts.
      error.value = e.message;
      return 'error';
    } finally {
      isLoading.value = false;
    }
  }

  /// A Pakistani mobile number as +923XXXXXXXXX (how the backend stores
  /// phones), or null if it isn't one. Accepts 03001234567, 3001234567,
  /// +923001234567, 923001234567 and spaced forms.
  static String? normalizePkPhone(String raw) {
    final match = RegExp(r'^(?:\+?92|0)?(3\d{9})$')
        .firstMatch(raw.replaceAll(RegExp(r'[\s-]'), ''));
    return match == null ? null : '+92${match.group(1)}';
  }

  /// Signed in, but not allowed into this app: revoke the token we just got.
  Future<String> _reject(String message, [String code = 'error']) async {
    try {
      await _api.post('/auth/logout', {});
    } catch (_) {}
    await _session.clear();
    error.value = message;
    return code;
  }

  @override
  void onClose() {
    phoneController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
