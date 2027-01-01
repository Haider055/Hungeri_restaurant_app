import 'dart:async';

import 'package:get/get.dart';

import '../models/outlet_status_model.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import 'HomeController.dart';
import 'load_controller.dart';

/// The "taking orders" switch for one outlet.
class OutletStatusController extends LoadController<OutletStatusModel> {
  OutletStatusController(this.outletId);
  final String outletId;

  StreamSubscription? _resync;

  @override
  void onInit() {
    super.onInit();
    _resync = RealtimeService.instance.resyncs.listen((_) => load());
  }

  @override
  void onClose() {
    _resync?.cancel();
    super.onClose();
  }

  OutletStatusModel _parse(dynamic res) =>
      OutletStatusModel.fromJson((res['data'] as Map).cast<String, dynamic>());

  @override
  Future<OutletStatusModel> fetchData() async =>
      _parse(await ApiService.instance.get('/outlets/$outletId/status'));

  /// POST open-for-orders. [minutes] (15, 30, 60 or 120) only goes with
  /// closing; without it the outlet stays closed until it is switched on.
  Future<void> setOpen(bool open, {int? minutes}) async {
    final saved = await save(
      () async => data.value = _parse(await ApiService.instance.post(
        '/outlets/$outletId/open-for-orders',
        {'open': open, if (!open && minutes != null) 'minutes': minutes},
      )),
      success: open ? 'You are taking orders.' : 'New orders are paused.',
      failure: 'Could not change it',
    );
    if (saved && Get.isRegistered<HomeController>()) {
      unawaited(Get.find<HomeController>().fetchMe(silent: true));
    }
  }
}
