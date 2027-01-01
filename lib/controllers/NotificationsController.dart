import 'dart:async';

import 'package:get/get.dart';
import '../models/notification_model.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';

/// The inbox, GET /vendor/notifications (newest first). Customer
/// cancellations and outlet changes reach the partner app only here and
/// over the socket, not by push.
class NotificationsController extends GetxController {
  final _api = ApiService.instance;

  final RxList<NotificationModel> items = <NotificationModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;
  final RxBool hasMore = false.obs;
  bool _loadingMore = false;
  int _page = 1;

  /// The bell badge, from GET /vendor/notifications/unread-count.
  final RxInt unreadCount = 0.obs;

  final List<StreamSubscription> _subs = [];

  @override
  void onInit() {
    super.onInit();
    refreshAll();
    final realtime = RealtimeService.instance;
    _subs.add(realtime.events
        .where((e) => e.isNotification)
        .listen((_) => refreshAll(silent: true)));
    _subs.add(realtime.resyncs.listen((_) => refreshAll(silent: true)));
  }

  @override
  void onClose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.onClose();
  }

  Future<void> refreshAll({bool silent = false}) =>
      Future.wait([fetch(silent: silent), fetchUnreadCount()]);

  Future<void> fetch({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    try {
      final res = await _api.get('/notifications');
      // Paginated: { data: [...], meta: {...} }
      final raw = res is Map ? res['data'] : res;
      final list = raw is Map ? raw['data'] : raw;
      items.value = list is List
          ? list
              .whereType<Map>()
              .map((e) => NotificationModel.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [];
      _page = 1;
      hasMore.value = _hasMore(res);
      error.value = '';
    } on ApiException catch (e) {
      if (!silent) error.value = e.message;
    } catch (_) {
      if (!silent) error.value = 'Something went wrong. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  static bool _hasMore(dynamic res) {
    final meta = res is Map ? res['meta'] : null;
    return meta is Map &&
        meta['current_page'] is num &&
        meta['last_page'] is num &&
        meta['current_page'] < meta['last_page'];
  }

  /// Older notifications, as the end of the list comes near.
  Future<void> loadMore() async {
    if (!hasMore.value || _loadingMore || isLoading.value) return;
    _loadingMore = true;
    try {
      final res = await _api.get('/notifications?page=${_page + 1}');
      final list = res is Map ? res['data'] : null;
      final known = {for (final n in items) n.id};
      // New ones push old ones onto the next page, so skip repeats.
      items.addAll([
        for (final m in (list as List? ?? const []).whereType<Map>())
          if (NotificationModel.fromJson(m.cast<String, dynamic>())
              case final n when !known.contains(n.id))
            n,
      ]);
      _page++;
      hasMore.value = _hasMore(res);
    } catch (_) {
      // Scrolling again retries.
    } finally {
      _loadingMore = false;
    }
  }

  Future<void> fetchUnreadCount() async {
    try {
      final res = await _api.get('/notifications/unread-count');
      final data = res is Map ? res['data'] : null;
      final n = data is num
          ? data
          : data is Map
              ? (data['count'] ?? data['unread'] ?? data['unread_count'])
              : null;
      if (n is num) unreadCount.value = n.toInt();
    } catch (_) {
      // Keep the last badge; the list still shows what's unread.
    }
  }

  /// Opening the inbox: POST /vendor/notifications/read-all.
  Future<void> markAllRead() async {
    if (unreadCount.value == 0 && items.every((n) => n.readAt != null)) return;
    unreadCount.value = 0;
    try {
      await _api.post('/notifications/read-all', {});
      final now = DateTime.now();
      items.value = [
        for (final n in items) n.readAt == null ? n.markedRead(now) : n,
      ];
    } catch (_) {
      await fetchUnreadCount();
    }
  }
}
