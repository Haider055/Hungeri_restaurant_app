import 'package:devstine_merchant/screens/home_screen.dart';
import 'package:devstine_merchant/screens/login_screen.dart';
import 'package:devstine_merchant/screens/menu_screen.dart';
import 'package:devstine_merchant/screens/notifications_screen.dart';
import 'package:devstine_merchant/screens/order_detail_screen.dart';
import 'package:devstine_merchant/screens/order_history_screen.dart';
import 'package:devstine_merchant/screens/orders_screen.dart';
import 'package:devstine_merchant/bindings/initial_binding.dart';
import 'package:devstine_merchant/splash_screen.dart';
import 'package:devstine_merchant/utils/app_routes.dart';
import 'package:get/get.dart';
import '../controllers/order_history_controller.dart';

class AppPages {
  static final List<GetPage> pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashScreen(),
      transition: Transition.fade,
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginScreen(),
      binding: LoginBinding(),
      transition: Transition.fade,
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeScreen(),
      binding: HomeBinding(),
      transition: Transition.fade,
    ),
    GetPage(
      name: AppRoutes.menu,
      page: () => const MenuScreen(),
      binding: MenuBinding(),
      transition: Transition.fade,
    ),
    GetPage(
      name: AppRoutes.orders,
      page: () => const OrdersScreen(),
      binding: OrdersBinding(),
      transition: Transition.fade,
    ),
    GetPage(
      name: AppRoutes.orderDetail,
      page: () => const OrderDetailScreen(),
      binding: OrderDetailBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.orderHistory,
      page: () => const OrderHistoryScreen(),
      binding: OutletBinding(OrderHistoryController.new),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsScreen(),
      transition: Transition.rightToLeft,
    ),
  ];
}
