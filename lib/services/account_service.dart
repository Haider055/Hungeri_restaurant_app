import 'dart:io';

import '../models/registration_model.dart';
import '../utils/app_constants.dart';
import 'api_service.dart';
import 'device_identity.dart';

/// The person behind the sign-in, and the way in for someone without one.
class AccountService {
  AccountService._();
  static final AccountService instance = AccountService._();

  final _api = ApiService.instance;

  // ── Signed in ─────────────────────────────────────────────────────────

  Future<void> updateProfile(Map<String, dynamic> body) =>
      _api.put('/auth/me', body);

  /// Signs out every other device.
  Future<void> changePassword(String current, String next) =>
      _api.put('/auth/me/password', {
        'current_password': current,
        'password': next,
        'password_confirmation': next,
      });

  Future<void> uploadPhoto(File file) => _api
      .multipart('POST', '/auth/me/avatar', fileField: 'avatar', file: file);

  Future<void> removePhoto() => _api.delete('/auth/me/avatar');

  // ── Forgotten password ────────────────────────────────────────────────

  /// Emails a 6-digit code. Answers the same whether or not anyone has it.
  Future<void> sendResetCode(String email) => _api
      .post(AppConstants.forgotPasswordUrl, {'email': email}, auth: false);

  Future<void> resetPassword(
          {required String email,
          required String code,
          required String password}) async =>
      _api.post(
          AppConstants.resetPasswordUrl,
          {
            'email': email,
            'code': code,
            'password': password,
            'password_confirmation': password,
            'device_name': await DeviceIdentity.name(),
          },
          auth: false);

  // ── Joining ───────────────────────────────────────────────────────────

  /// Whether a new restaurant's phone is checked by SMS, which only the web
  /// sign-up can do.
  Future<bool> signUpNeedsSms() async {
    final res = await _api.get(AppConstants.otpStatusUrl, auth: false);
    final data = res is Map ? (res['data'] ?? res) : null;
    return data is Map && data['restaurant'] == true;
  }

  Future<List<(String, String)>> businessTypes() async {
    final res = await _api.get('/business-types', auth: false);
    final list = res is Map ? res['data'] : null;
    return [
      for (final t in (list as List? ?? const []).whereType<Map>())
        ('${t['value']}', '${t['label']}'),
    ];
  }

  Future<RegistrationModel> register(Map<String, dynamic> body) async =>
      _registration(await _api.post('/registrations', body, auth: false));

  Future<RegistrationModel> registration(String id) async =>
      _registration(await _api.get('/registrations/$id', auth: false));

  RegistrationModel _registration(dynamic res) {
    final data = res is Map ? res['data'] : null;
    if (data is! Map) {
      throw ApiException('Invalid server response.', statusCode: 0);
    }
    return RegistrationModel.fromJson(data.cast<String, dynamic>());
  }
}
