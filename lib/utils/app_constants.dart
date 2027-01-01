class AppConstants {
  AppConstants._();

  static const String _site =
      'https://chocolate-pheasant-698535.hostingersite.com';
  static const String _apiRoot = '$_site/api/v1';

  /// Every call the app makes is relative to this: /auth/login, /me,
  /// /outlets/{outlet}/orders/live, /notifications, /devices ...
  /// If a call 404s, check for a missing /vendor first.
  static const String baseUrl = '$_apiRoot/vendor';
  static const String tokenKey = 'merchant_auth_token';
  static const String userKey = 'merchant_user_data';

  // Pusher Channels (public values, safe to ship; the secret stays on the server)
  static const String pusherKey = '24f8be8a0ba8998cb3d1';
  static const String pusherCluster = 'ap2';

  /// The one route outside /vendor: Pusher channel auth (realtime doc).
  /// /vendor/broadcasting/auth is a 404 (checked against live 23 Nov 2026).
  static const String broadcastingAuthUrl = '$_apiRoot/broadcasting/auth';

  /// Also outside /vendor: what someone who can't sign in yet needs.
  static const String forgotPasswordUrl = '$_apiRoot/auth/password/forgot';
  static const String resetPasswordUrl = '$_apiRoot/auth/password/reset';
  static const String otpStatusUrl = '$_apiRoot/auth/otp';

  /// The web sign-up, which can check a phone number by SMS.
  static const String webSignUpUrl = '$_site/partner/register';

  // Sent as `app` when registering the device for FCM
  static const String deviceApp = 'vendor';

  // Android notification channel every Hungeri push is sent on
  static const String ordersChannelId = 'orders';

  // Fallback refresh for live screens while the socket is down
  static const Duration livePollInterval = Duration(seconds: 45);
}
