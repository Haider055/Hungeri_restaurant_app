import 'dart:async';

import 'package:get/get.dart';
import '../models/notification_model.dart';
import '../models/order_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/push_service.dart';
import '../services/realtime_service.dart';
import '../services/session_service.dart';
import '../services/storage_service.dart';
import '../utils/app_constants.dart';

class HomeController extends GetxController {
  final _api = ApiService.instance;
  final _session = SessionService.instance;
  final _realtime = RealtimeService.instance;
  final _push = PushService.instance;

  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;
  final RxSet<String> goingLiveOutletIds = <String>{}.obs;

  final List<StreamSubscription> _subs = [];
  Timer? _poll;
  Timer? _debounce;
  bool _deviceRegistered = false;

  UserModel? get me => _session.user.value;
  RxBool get isLiveConnected => _realtime.connected;

  @override
  void onInit() {
    super.onInit();
    _realtime.onUnauthorized =
        () => AuthService.instance.signOut(remote: false);
    _subs.add(_realtime.events.listen(_onRealtimeEvent));
    _subs.add(_realtime.resyncs.listen((_) => _scheduleRefresh()));
    _poll = Timer.periodic(AppConstants.livePollInterval, (_) {
      if (!_realtime.connected.value) fetchMe(silent: true);
    });
    fetchMe();
  }

  @override
  void onReady() {
    super.onReady();
    _push.setHomeReady(true);
  }

  @override
  void onClose() {
    for (final s in _subs) {
      s.cancel();
    }
    _poll?.cancel();
    _debounce?.cancel();
    super.onClose();
  }

  Future<void> fetchMe({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    try {
      // GET /vendor/me: identity plus the whole home screen.
      final res = await _api.get('/me');
      final data = res['data'] as Map<String, dynamic>?;
      if (data != null) {
        await _session.saveUser(UserModel.fromJson(data));
        error.value = '';
        await _startLive();
      }
    } on UnauthorizedException {
      await logout(remote: false);
    } on ApiException catch (e) {
      if (!silent) error.value = e.message;
    } catch (e) {
      if (!silent) error.value = 'Something went wrong. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  /// Listen to every outlet this user may manage orders for, plus their
  /// personal inbox channel.
  Future<void> _startLive() async {
    final user = me;
    final token = await StorageService.instance.getToken();
    if (user == null || token == null) return;

    final channels = <String>{
      RealtimeService.userChannel(user.id),
      for (final o in user.outlets)
        if (o.abilities.isEmpty || o.abilities.contains('orders.manage'))
          RealtimeService.outletChannel(o.id),
    };
    await _realtime.start(token: token, channels: channels);

    if (!_deviceRegistered) {
      _deviceRegistered = true;
      unawaited(_push.ensureDeviceRegistered());
    }
  }

  void _onRealtimeEvent(RealtimeEvent e) {
    if (e.name == RealtimeEvent.orderPlaced && e.orderId != null) {
      // Ring for new orders even when the outlet auto-accepts.
      _push.alertNewOrder(
        orderId: e.orderId!,
        outletId: e.outletId,
        code: e.data['code']?.toString(),
        status: OrderStatus.fromApi(e.data['status']?.toString()),
      );
    }
    if (e.isNotification) {
      final n = NotificationModel.fromJson(e.data);
      // Not sent by push, so this banner is the only live alert.
      if (n.type == 'OrderCancelledByCustomer' ||
          n.type == 'OrderCancelledNoRider') {
        _push.showAlert(
          title: n.title.isNotEmpty ? n.title : 'Order cancelled',
          body: n.body,
          data: {
            'type': n.type,
            if (n.orderId != null) 'order_id': n.orderId,
            if (n.outletId != null) 'outlet_id': n.outletId,
          },
        );
      }
    }
    if (e.isOrderEvent || e.isNotification) _scheduleRefresh();
  }

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () => fetchMe(silent: true));
  }

  Future<void> goLive(String outletId) async {
    if (goingLiveOutletIds.contains(outletId)) return;
    goingLiveOutletIds.add(outletId);
    try {
      await _api.post('/outlets/$outletId/go-live', {});
      await fetchMe();
    } on UnauthorizedException {
      await logout(remote: false);
    } on ApiException catch (e) {
      Get.snackbar('Could not go live', e.message);
    } catch (e) {
      Get.snackbar(
          'Could not go live', 'Something went wrong. Please try again.');
    } finally {
      goingLiveOutletIds.remove(outletId);
    }
  }

  Future<void> logout({bool remote = true}) =>
      AuthService.instance.signOut(remote: remote);
}
