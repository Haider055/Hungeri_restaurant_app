import 'dart:async';

import 'package:get/get.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/order_service.dart';
import '../services/realtime_service.dart';
import '../services/session_service.dart';
import '../utils/app_constants.dart';

/// The live order board for one outlet.
class OrdersController extends GetxController {
  OrdersController(this.outletId);

  final String outletId;

  final _orders = OrderService.instance;
  final _realtime = RealtimeService.instance;

  final RxList<OrderModel> orders = <OrderModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;
  final RxSet<String> busyOrderIds = <String>{}.obs;

  /// Ticks every 30 s so "x min ago" / "Due in" labels stay fresh.
  final Rx<DateTime> now = DateTime.now().obs;

  final List<StreamSubscription> _subs = [];
  Timer? _poll;
  Timer? _ticker;
  Timer? _debounce;

  String get outletName {
    for (final o in SessionService.instance.user.value?.outlets ?? const []) {
      if (o.id == outletId) return o.name;
    }
    return 'Orders';
  }

  List<OrderModel> _where(bool Function(OrderModel o) test) =>
      orders.where(test).toList()
        ..sort((a, b) => b.placedAt.compareTo(a.placedAt));

  // Oldest first: the order waiting longest is the most urgent.
  List<OrderModel> get incoming => _where((o) => o.status.isNew)
    ..sort((a, b) => a.placedAt.compareTo(b.placedAt));
  List<OrderModel> get active => _where((o) => o.inActiveTab);
  List<OrderModel> get past => _where((o) => o.inPastTab);

  @override
  void onInit() {
    super.onInit();
    fetch();
    _subs.add(_realtime.events
        .where((e) => e.isOrderEvent && e.outletId == outletId)
        .listen((_) => _scheduleRefresh()));
    _subs.add(_realtime.resyncs.listen((_) => _scheduleRefresh()));
    _poll = Timer.periodic(AppConstants.livePollInterval, (_) {
      if (!_realtime.connected.value) fetch(silent: true);
    });
    _ticker = Timer.periodic(
        const Duration(seconds: 30), (_) => now.value = DateTime.now());
  }

  @override
  void onClose() {
    for (final s in _subs) {
      s.cancel();
    }
    _poll?.cancel();
    _ticker?.cancel();
    _debounce?.cancel();
    super.onClose();
  }

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(
        const Duration(milliseconds: 400), () => fetch(silent: true));
  }

  Future<void> fetch({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    try {
      orders.value = await _orders.list(outletId);
      error.value = '';
    } on UnauthorizedException {
      await AuthService.instance.signOut(remote: false);
    } on ApiException catch (e) {
      if (!silent || orders.isEmpty) error.value = e.message;
    } catch (e) {
      if (!silent || orders.isEmpty) {
        error.value = 'Something went wrong. Please try again.';
      }
    } finally {
      isLoading.value = false;
    }
  }

  OrderModel? byId(String id) => orders.firstWhereOrNull((o) => o.id == id);

  void _upsert(OrderModel o) {
    final i = orders.indexWhere((x) => x.id == o.id);
    if (i == -1) {
      orders.add(o);
    } else {
      orders[i] = o;
    }
  }

  // ── Actions ─────────────────────────────────────────────────────────
  // Each returns null on success, or the error (already shown as a snackbar).

  Future<ApiException?> accept(OrderModel order, {required int prepMinutes}) =>
      _run(
        order,
        () => _orders.accept(outletId, order.id, prepMinutes: prepMinutes),
        // Accepting a now-order starts it: the server moves it straight on to
        // `preparing`. One for later stays `accepted` until it's time to cook.
        success: order.isScheduled
            ? 'Order ${order.displayCode} accepted for later.'
            : 'Order ${order.displayCode} accepted. Start preparing it.',
      );

  Future<ApiException?> reject(OrderModel order, ReasonChoice r) => _run(
        order,
        () => _orders.reject(outletId, order.id,
            reason: r.reason, note: r.note),
        success: 'Order ${order.displayCode} rejected.',
      );

  Future<ApiException?> cancel(OrderModel order, ReasonChoice r) => _run(
        order,
        () => _orders.cancel(outletId, order.id,
            reason: r.reason, note: r.note),
        success: 'Order ${order.displayCode} cancelled.',
      );

  Future<ApiException?> advance(OrderModel order, OrderStep step) => _run(
        order,
        () => _orders.advance(outletId, order.id, step.to),
        success: 'Order ${order.displayCode} updated.',
      );

  Future<ApiException?> _run(
    OrderModel order,
    Future<OrderModel?> Function() call, {
    required String success,
  }) async {
    if (busyOrderIds.contains(order.id)) return null;
    busyOrderIds.add(order.id);
    try {
      final updated = await call();
      Get.snackbar('Done', success, snackPosition: SnackPosition.BOTTOM);
      // Writes return the whole order: use it rather than refetching.
      if (updated != null) {
        _upsert(updated);
      } else {
        await fetch(silent: true);
      }
      return null;
    } on UnauthorizedException {
      await AuthService.instance.signOut(remote: false);
      return UnauthorizedException();
    } on ApiException catch (e) {
      // The order may have moved on elsewhere (auto-accept, another device).
      await fetch(silent: true);
      // 403: right route, but this person's role lacks the ability.
      Get.snackbar('Could not update order',
          e.statusCode == 403 ? "Your role isn't allowed to do this." : e.message,
          snackPosition: SnackPosition.BOTTOM);
      return e;
    } finally {
      busyOrderIds.remove(order.id);
    }
  }
}
