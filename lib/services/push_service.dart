import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../models/order_model.dart';
import '../utils/app_constants.dart';
import '../utils/app_routes.dart';
import 'api_service.dart';
import 'realtime_service.dart';
import 'session_service.dart';
import 'storage_service.dart';

/// FCM push (app closed / in background) plus local alerts while the app is
/// open. Every Hungeri push arrives on the high-importance `orders` channel.
class PushService {
  PushService._();
  static final PushService instance = PushService._();

  static const _channel = AndroidNotificationChannel(
    AppConstants.ordersChannelId,
    'Orders',
    description: 'New orders and order updates',
    importance: Importance.max,
  );

  final _local = FlutterLocalNotificationsPlugin();
  bool _firebaseReady = false;
  String? _fcmToken;
  StreamSubscription<String>? _tokenSub;

  /// Alerts already shown, so a socket `order.placed` and the FCM
  /// `new_order` for the same order only ring once.
  final Set<String> _alerted = {};

  /// A notification tap that arrived before the dashboard was ready.
  Map<String, dynamic>? _pendingTap;
  bool _homeReady = false;

  bool get isAvailable => _firebaseReady;

  /// Call once from main(), before runApp.
  Future<void> init() async {
    await _initLocal();
    try {
      // Needs android/app/google-services.json (and the iOS plist).
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (e) {
      debugPrint('[Push] Firebase not configured, push disabled: $e');
      return;
    }

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((m) => openFromTap(m.data));
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _pendingTap = initial.data;
  }

  Future<void> _initLocal() async {
    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (r) {
          final payload = r.payload;
          if (payload == null || payload.isEmpty) return;
          openFromTap((jsonDecode(payload) as Map).cast<String, dynamic>());
        },
      );
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);
      final launch = await _local.getNotificationAppLaunchDetails();
      final payload = launch?.notificationResponse?.payload;
      if (launch?.didNotificationLaunchApp == true &&
          payload != null &&
          payload.isNotEmpty) {
        _pendingTap = (jsonDecode(payload) as Map).cast<String, dynamic>();
      }
    } catch (e) {
      debugPrint('[Push] local notifications unavailable: $e');
    }
  }

  // ── Device registration ──────────────────────────────────────────────

  /// This phone's FCM token, for the login request. Null when Firebase isn't
  /// set up or the token can't be fetched quickly; login must not wait on it.
  Future<String?> fcmToken() async {
    if (!_firebaseReady) return _fcmToken;
    try {
      final token = await FirebaseMessaging.instance
          // ignore: deprecated_member_use
          .getToken()
          .timeout(const Duration(seconds: 5));
      if (token != null) _fcmToken = token;
    } catch (e) {
      debugPrint('[Push] no FCM token for login: $e');
    }
    return _fcmToken;
  }

  /// On app start while signed in: asks for notification permission and
  /// makes sure the server has the current token. Login already sends it,
  /// so this only calls POST /vendor/devices when Firebase has a new one.
  Future<void> ensureDeviceRegistered() async {
    if (!_firebaseReady) return;
    try {
      final messaging = FirebaseMessaging.instance;
      // Android 13+: POST_NOTIFICATIONS runtime permission.
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
          alert: false, badge: true, sound: false);
      // The backend registers FCM *registration tokens*. The newer
      // register()/onRegistered API hands out Firebase Installation IDs
      // instead, so keep the token API until the server supports FIDs.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null &&
          token != StorageService.instance.registeredFcmToken) {
        await _sendToken(token);
      }
      // ignore: deprecated_member_use
      _tokenSub ??= messaging.onTokenRefresh.listen(_sendToken);
    } catch (e) {
      debugPrint('[Push] register failed: $e');
    }
  }

  /// POST /vendor/devices. The route marks the handset as the restaurant
  /// app, so only the token and platform are sent.
  Future<void> _sendToken(String token) async {
    _fcmToken = token;
    if (!SessionService.instance.isLoggedIn) return;
    try {
      await ApiService.instance.post('/devices', {
        'token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
      });
      await StorageService.instance.setRegisteredFcmToken(token);
    } catch (e) {
      debugPrint('[Push] device registration failed: $e');
    }
  }

  /// On sign-out, before the API token is revoked.
  Future<void> unregisterDevice() async {
    await _tokenSub?.cancel();
    _tokenSub = null;
    if (!_firebaseReady) return;
    try {
      final token = _fcmToken ??
          // ignore: deprecated_member_use
          await FirebaseMessaging.instance.getToken();
      if (token != null) {
        // DELETE /vendor/devices
        await ApiService.instance.delete('/devices', {'token': token});
      }
    } catch (e) {
      debugPrint('[Push] unregister failed: $e');
    }
    _fcmToken = null;
  }

  // ── Foreground alerts ────────────────────────────────────────────────

  void _onForegroundMessage(RemoteMessage m) {
    final data = m.data;
    final type = data['type'];
    final orderId = data['order_id']?.toString();
    final outletId = data['outlet_id']?.toString();

    if (type == 'new_order' && orderId != null) {
      alertNewOrder(
        orderId: orderId,
        outletId: outletId,
        title: m.notification?.title,
        body: m.notification?.body,
        status: OrderStatus.fromApi(data['status']?.toString()),
        isReminder: isReminder(data),
      );
      if (outletId != null) {
        // Refresh the board/dashboard as if the socket had told us.
        RealtimeService.instance.inject(RealtimeEvent(
          RealtimeService.outletChannel(outletId),
          RealtimeEvent.orderPlaced,
          {'id': orderId, 'status': data['status']},
        ));
      }
      return;
    }

    final n = m.notification;
    if (n != null) {
      showAlert(title: n.title ?? 'Hungeri', body: n.body ?? '', data: data);
    }
  }

  /// "Order HG-7KQ2MX is still waiting": sent every few minutes until someone
  /// answers. It has the type of a new order, plus `"reminder": "1"`.
  static bool isReminder(Map<String, dynamic> data) =>
      data['reminder']?.toString() == '1';

  /// New order: ring once per order, whichever channel heard it first. Every
  /// reminder rings again: the order is cancelled if nobody answers it.
  void alertNewOrder({
    required String orderId,
    String? outletId,
    String? code,
    OrderStatus? status,
    String? title,
    String? body,
    bool isReminder = false,
  }) {
    if (!_alerted.add(orderId) && !isReminder) return;
    if (_alerted.length > 200) _alerted.remove(_alerted.first);
    // An outlet that auto-accepts gets it already `preparing`, or `accepted`
    // when it was ordered for later.
    final auto =
        status == OrderStatus.accepted || status == OrderStatus.preparing;
    showAlert(
      title: title ?? 'New order${code != null ? ' $code' : ''}',
      body: body ??
          (auto
              ? 'Accepted automatically. Start preparing.'
              : 'Tap to accept.'),
      data: {
        'type': 'new_order',
        'order_id': orderId,
        if (outletId != null) 'outlet_id': outletId,
      },
    );
  }

  /// Heads-up notification with sound on the `orders` channel.
  Future<void> showAlert({
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async {
    try {
      await _local.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        title: title,
        body: body,
        payload: jsonEncode(data),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.message,
          ),
          iOS: const DarwinNotificationDetails(
              presentAlert: true, presentSound: true),
        ),
      );
    } catch (e) {
      // No notification permission: fall back to an in-app banner.
      Get.snackbar(title, body,
          snackPosition: SnackPosition.TOP, onTap: (_) => openFromTap(data));
    }
  }

  // ── Tap routing ──────────────────────────────────────────────────────

  /// Dashboard calls this once it is on screen.
  void setHomeReady(bool ready) {
    _homeReady = ready;
    if (ready && _pendingTap != null) {
      final tap = _pendingTap!;
      _pendingTap = null;
      Future.delayed(const Duration(milliseconds: 300), () => openFromTap(tap));
    }
  }

  /// A tapped push or alert: for now, back to the dashboard (refreshed).
  /// Switch to [openOrder] to land on the order itself instead.
  void openFromTap(Map<String, dynamic> data) {
    if (!SessionService.instance.isLoggedIn) return;
    if (!_homeReady) {
      _pendingTap = data;
      return;
    }
    Get.until((route) => route.settings.name == AppRoutes.home);
    RealtimeService.instance.resync();
  }

  /// `new_order` opens the board on that order; anything else the inbox.
  void openOrder(Map<String, dynamic> data) {
    if (!SessionService.instance.isLoggedIn || !_homeReady) return;
    final orderId = data['order_id']?.toString();
    final outletId = data['outlet_id']?.toString();

    Get.until((route) => route.settings.name == AppRoutes.home);
    if (outletId != null && outletId.isNotEmpty) {
      Get.toNamed(AppRoutes.orders, arguments: outletId);
      if (orderId != null && orderId.isNotEmpty) {
        // Let the board build first; the detail screen reads its controller.
        Future.delayed(const Duration(milliseconds: 350), () {
          Get.toNamed(AppRoutes.orderDetail,
              arguments: OrderRef(outletId: outletId, orderId: orderId));
        });
      }
    } else {
      Get.toNamed(AppRoutes.notifications);
    }
  }
}
