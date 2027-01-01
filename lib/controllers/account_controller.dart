import 'dart:io';

import '../services/account_service.dart';
import '../services/auth_service.dart';
import 'load_controller.dart';
import 'outlet_settings_controller.dart' show refreshHome;

class AccountController extends ApiController {
  final _service = AccountService.instance;

  Future<void> saveProfile(Map<String, dynamic> body) async {
    if (await save(() => _service.updateProfile(body),
        success: 'Your details are saved.')) {
      refreshHome();
    }
  }

  Future<bool> changePassword(String current, String next) =>
      save(() => _service.changePassword(current, next),
          success: 'Password changed. Other devices were signed out.',
          close: true);

  Future<void> uploadPhoto(File file) async {
    if (await save(() => _service.uploadPhoto(file),
        success: 'Photo updated.', failure: 'Could not upload')) {
      refreshHome();
    }
  }

  Future<void> removePhoto() async {
    if (await save(_service.removePhoto,
        success: 'Photo removed.', failure: 'Could not remove')) {
      refreshHome();
    }
  }

  Future<void> signOutEverywhere() =>
      AuthService.instance.signOut(everywhere: true);
}
