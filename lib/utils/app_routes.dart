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
  static const String hours = '/outlet/hours';
  static const String outletSettings = '/outlet/settings';
  static const String team = '/outlet/team';
  static const String payouts = '/outlet/payouts';
  static const String reports = '/outlet/reports';
  static const String reviews = '/outlet/reviews';
  static const String promotions = '/outlet/promotions';
  static const String notifications = '/notifications';
  static const String account = '/account';
  static const String forgotPassword = '/forgot-password';
  static const String signUp = '/sign-up';

  static const List<String> protected = [
    home,
    orders,
    orderDetail,
    orderHistory,
    menu,
    outlet,
    hours,
    outletSettings,
    team,
    payouts,
    reports,
    reviews,
    promotions,
    notifications,
    account,
  ];
}
