import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../utils/app_routes.dart';
import 'api_service.dart';
import 'push_service.dart';
import 'realtime_service.dart';
import 'session_service.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  bool _signingOut = false;

  /// [remote] is false when the token is already dead (401), so there is
  /// nothing to unregister or revoke on the server.
  ///
  /// [everywhere] signs out this person's other phones and browsers too.
  Future<void> signOut({bool remote = true, bool everywhere = false}) async {
    if (_signingOut) return;
    _signingOut = true;
    try {
      PushService.instance.setHomeReady(false);
      await RealtimeService.instance.stop();
      if (remote) {
        // The doc: unregister the device before revoking the API token.
        await PushService.instance.unregisterDevice();
        try {
          await ApiService.instance.post(everywhere ? '/auth/logout-all' : '/auth/logout', {});
        } catch (e) {
          debugPrint('[Auth] logout request failed: $e');
        }
      }
      await SessionService.instance.clear();
      Get.offAllNamed(AppRoutes.login);
    } finally {
      _signingOut = false;
    }
  }
}
