import 'dart:io';

import 'package:get/get.dart';

import '../models/outlet_settings_model.dart';
import '../services/outlet_service.dart';
import 'HomeController.dart';
import 'load_controller.dart';

class OutletSettingsController extends LoadController<OutletSettings> {
  OutletSettingsController(this.outletId);
  final String outletId;

  final _service = OutletService.instance;

  @override
  Future<OutletSettings> fetchData() => _service.settings(outletId);

  Future<void> saveSettings(Map<String, dynamic> body) async {
    final saved = await save(
        () async => data.value = await _service.saveSettings(outletId, body),
        success: 'Settings saved.');
    if (saved) refreshHome();
  }

  Future<void> uploadPhoto(String kind, File file) => save(() async {
        await _service.uploadPhoto(outletId, kind, file);
        data.value = await fetchData();
      }, success: 'Photo updated.', failure: 'Could not upload');

  Future<void> removePhoto(String kind) => save(() async {
        await _service.removePhoto(outletId, kind);
        data.value = await fetchData();
      }, success: 'Photo removed.', failure: 'Could not remove');
}

/// The dashboard shows names and photos too.
void refreshHome() {
  if (Get.isRegistered<HomeController>()) {
    Get.find<HomeController>().fetchMe(silent: true);
  }
}
