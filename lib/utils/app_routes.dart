class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String home = '/home';
  static const String orders = '/orders';
  static const String orderDetail = '/order-detail';
  static const String orderHistory = '/order-history';
  static const String menu = '/menu';
  static const String outlet = '/outlet';
  static const String payouts = '/outlet/payouts';
  static const String reports = '/outlet/reports';
  static const String reviews = '/outlet/reviews';
  static const String promotions = '/outlet/promotions';
  static const String notifications = '/notifications';
  static const String profile = '/profile';

  static const List<String> protected = [
    home,
    orders,
    orderDetail,
    orderHistory,
    menu,
    outlet,
    payouts,
    reports,
    reviews,
    promotions,
    notifications,
    profile,
  ];
}
