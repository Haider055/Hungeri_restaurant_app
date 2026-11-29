import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:pusher_channels_flutter/pusher_channels_flutter.dart';

import '../utils/app_constants.dart';
import 'api_service.dart';

/// A signal from the socket. Per the realtime doc, treat it only as
/// "something changed" and refetch over REST; never build state from [data].
class RealtimeEvent {
  final String channel;
  final String name;
  final Map<String, dynamic> data;

  const RealtimeEvent(this.channel, this.name, this.data);

  static const orderPlaced = 'order.placed';
  static const orderUpdated = 'order.updated';
  static const orderRider =
      'order.rider'; // a rider took or handed back a delivery
  static const notification =
      r'Illuminate\Notifications\Events\BroadcastNotificationCreated';

  bool get isOrderEvent =>
      name == orderPlaced || name == orderUpdated || name == orderRider;
  bool get isNotification => name == notification;

  /// Outlet id from a `private-outlet.{id}` channel.
  String? get outletId => channel.startsWith(RealtimeService.outletPrefix)
      ? channel.substring(RealtimeService.outletPrefix.length)
      : null;

  String? get orderId =>
      (isOrderEvent ? data['id'] : data['order_id'])?.toString();
}

/// One Pusher connection per signed-in user, shared by every screen.
///
/// Lifecycle rules from the doc: connect only in the foreground, refetch on
/// every reconnect ([resyncs]), never depend on the socket ([connected] lets
/// screens fall back to a slow poll), 401 signs out, 403 is not retried.
class RealtimeService {
  RealtimeService._();
  static final RealtimeService instance = RealtimeService._();

  static const outletPrefix = 'private-outlet.';
  static String outletChannel(String outletId) => '$outletPrefix$outletId';
  static String userChannel(String userId) => 'private-users.$userId';

  final _pusher = PusherChannelsFlutter.getInstance();
  final _events = StreamController<RealtimeEvent>.broadcast();
  final _resyncs = StreamController<void>.broadcast();

  final RxBool connected = false.obs;

  /// Called when the broadcasting auth endpoint answers 401.
  Future<void> Function()? onUnauthorized;

  String? _token;
  bool _initialised = false;
  bool _foreground = true;
  final Set<String> _subscribed = {};
  final Set<String> _forbidden = {};

  Stream<RealtimeEvent> get events => _events.stream;

  /// Fires after every (re)connect and app resume: reload what is on screen.
  Stream<void> get resyncs => _resyncs.stream;

  bool get isStarted => _token != null;

  /// Connect (or reconnect with a new token) and listen to [channels].
  Future<void> start({
    required String token,
    required Iterable<String> channels,
  }) async {
    try {
      if (_token != token || !_initialised) {
        await _teardown();
        _token = token;
        await _pusher.init(
          apiKey: AppConstants.pusherKey,
          cluster: AppConstants.pusherCluster,
          useTLS: true,
          onConnectionStateChange: _onStateChange,
          onError: (message, code, e) =>
              debugPrint('[Realtime] error $code: $message'),
          onSubscriptionSucceeded: (channel, _) =>
              debugPrint('[Realtime] subscribed $channel'),
          onSubscriptionError: (message, e) =>
              debugPrint('[Realtime] subscription error: $message'),
          onEvent: _onEvent,
          onAuthorizer: _authorize,
        );
        _initialised = true;
      }
      await setChannels(channels);
      if (_foreground && !connected.value) await _pusher.connect();
    } catch (e) {
      // The REST pull-to-refresh and slow poll keep the app working.
      debugPrint('[Realtime] start failed: $e');
    }
  }

  /// Subscribe to exactly [channels], dropping any others.
  Future<void> setChannels(Iterable<String> channels) async {
    if (!_initialised) return;
    final wanted = channels.where((c) => !_forbidden.contains(c)).toSet();
    for (final c in _subscribed.difference(wanted).toList()) {
      _subscribed.remove(c);
      await _safe(() => _pusher.unsubscribe(channelName: c));
    }
    for (final c in wanted.difference(_subscribed)) {
      _subscribed.add(c);
      await _safe(() => _pusher.subscribe(channelName: c));
    }
  }

  /// Sign-out or token change: drop everything.
  Future<void> stop() async {
    await _teardown();
    _token = null;
    _forbidden.clear();
  }

  Future<void> setForeground(bool foreground) async {
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (!_initialised || _token == null) return;
    if (foreground) {
      _resyncs.add(null);
      await _safe(_pusher.connect);
    } else {
      await _safe(_pusher.disconnect);
    }
  }

  /// Ask every open screen to reload, e.g. after a notification tap.
  void resync() => _resyncs.add(null);

  /// Lets a foreground FCM message drive the same refresh path as the socket.
  void inject(RealtimeEvent event) => _events.add(event);

  Future<void> _teardown() async {
    if (!_initialised) return;
    for (final c in _subscribed.toList()) {
      await _safe(() => _pusher.unsubscribe(channelName: c));
    }
    _subscribed.clear();
    await _safe(_pusher.disconnect);
    _initialised = false;
    connected.value = false;
  }

  void _onStateChange(String current, String previous) {
    debugPrint('[Realtime] $previous -> $current');
    final isUp = current == 'CONNECTED';
    connected.value = isUp;
    // Events sent while we were offline are not replayed.
    if (isUp) _resyncs.add(null);
  }

  void _onEvent(PusherEvent e) {
    if (e.eventName.startsWith('pusher:')) return;
    debugPrint('[Realtime] ${e.channelName} ${e.eventName} ${e.data}');
    final data = _decode(e.data);
    if (data == null) return;
    _events.add(RealtimeEvent(e.channelName, e.eventName, data));
  }

  Future<dynamic> _authorize(
      String channelName, String socketId, dynamic options) async {
    try {
      final res = await ApiService.instance.postForm(
        AppConstants.broadcastingAuthUrl,
        {'socket_id': socketId, 'channel_name': channelName},
        // The native client blocks on this answer: keep it short.
        timeout: const Duration(seconds: 10),
      );
      return res; // {"auth": "key:signature"}
    } on UnauthorizedException {
      debugPrint('[Realtime] auth 401 for $channelName');
      Future.microtask(() => onUnauthorized?.call());
    } on ApiException catch (e) {
      if (e.statusCode == 403) {
        // Not allowed to listen here: do not retry this channel.
        debugPrint('[Realtime] auth 403 for $channelName');
        _forbidden.add(channelName);
        _subscribed.remove(channelName);
        Future.microtask(
            () => _safe(() => _pusher.unsubscribe(channelName: channelName)));
      } else {
        debugPrint('[Realtime] auth failed for $channelName: ${e.message}');
      }
    } catch (e) {
      debugPrint('[Realtime] auth failed for $channelName: $e');
    }
    return null;
  }

  Map<String, dynamic>? _decode(dynamic raw) {
    try {
      final v = raw is String ? (raw.isEmpty ? null : jsonDecode(raw)) : raw;
      return v is Map ? v.cast<String, dynamic>() : null;
    } catch (_) {
      return null; // Ignore what we do not understand.
    }
  }

  Future<void> _safe(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      debugPrint('[Realtime] $e');
    }
  }
}
