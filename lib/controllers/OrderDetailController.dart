import 'dart:async';

import 'package:get/get.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/order_service.dart';
import '../services/realtime_service.dart';
import '../utils/app_constants.dart';
import 'OrdersController.dart';

class OrderDetailController extends GetxController {
  final OrderRef ref = Get.arguments as OrderRef;

  final _realtime = RealtimeService.instance;

  final Rxn<OrderModel> order = Rxn<OrderModel>();
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;

  final List<StreamSubscription> _subs = [];
  Timer? _poll;

  OrdersController get board => Get.find<OrdersController>();

  bool get isBusy => board.busyOrderIds.contains(ref.orderId);

  @override
  void onInit() {
    super.onInit();
    order.value = board.byId(ref.orderId);
    load();
    _subs.add(_realtime.events
        .where((e) => e.isOrderEvent && e.orderId == ref.orderId)
        .listen((_) => load()));
    _subs.add(_realtime.resyncs.listen((_) => load()));
    _poll = Timer.periodic(AppConstants.livePollInterval, (_) {
      if (!_realtime.connected.value) load();
    });
  }

  @override
  void onClose() {
    for (final s in _subs) {
      s.cancel();
    }
    _poll?.cancel();
    super.onClose();
  }

  Future<void> load() async {
    if (order.value == null) isLoading.value = true;
    try {
      order.value = await OrderService.instance.show(ref.outletId, ref.orderId);
      error.value = '';
    } on UnauthorizedException {
      await AuthService.instance.signOut(remote: false);
    } on ApiException catch (e) {
      // Fall back to the board's copy (no items) if the detail call fails.
      order.value ??= board.byId(ref.orderId);
      error.value = e.message;
    } catch (_) {
      order.value ??= board.byId(ref.orderId);
      error.value = 'Something went wrong. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<ApiException?> accept({required int prepMinutes}) =>
      _after(board.accept(order.value!, prepMinutes: prepMinutes));

  Future<ApiException?> reject(ReasonChoice r) =>
      _after(board.reject(order.value!, r));

  Future<ApiException?> cancel(ReasonChoice r) =>
      _after(board.cancel(order.value!, r));

  Future<ApiException?> advance(OrderStep step) =>
      _after(board.advance(order.value!, step));

  /// After an action the board holds the order the server returned. Use it
  /// if it's the full order (with items); otherwise fetch the detail.
  Future<ApiException?> _after(Future<ApiException?> action) async {
    final err = await action;
    final fresh = board.byId(ref.orderId);
    if (err == null && fresh != null && fresh.items.isNotEmpty) {
      order.value = fresh;
    } else {
      await load();
    }
    return err;
  }
}
