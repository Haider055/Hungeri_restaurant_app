class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String home = '/home';
  static const String orders = '/orders';
  static const String orderDetail = '/order-detail';
  static const String orderHistory = '/order-history';
  static const String menu = '/menu';
  static const String notifications = '/notifications';
  static const String profile = '/profile';

  static const List<String> protected = [
    home,
    orders,
    orderDetail,
    orderHistory,
    menu,
    notifications,
    profile,
  ];
}
