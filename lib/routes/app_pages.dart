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
import '../controllers/payouts_controller.dart';
import '../controllers/promotions_controller.dart';
import '../controllers/reports_controller.dart';
import '../controllers/reviews_controller.dart';
import '../screens/outlet_screen.dart';
import '../screens/payouts_screen.dart';
import '../screens/promotions_screen.dart';
import '../screens/reports_screen.dart';
import '../screens/reviews_screen.dart';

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
      name: AppRoutes.outlet,
      page: () => OutletScreen(outletId: Get.arguments as String),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.payouts,
      page: () => const PayoutsScreen(),
      binding: OutletBinding(PayoutsController.new),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.reports,
      page: () => const ReportsScreen(),
      binding: OutletBinding(ReportsController.new),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.reviews,
      page: () => const ReviewsScreen(),
      binding: OutletBinding(ReviewsController.new),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.promotions,
      page: () => const PromotionsScreen(),
      binding: OutletBinding(PromotionsController.new),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsScreen(),
      transition: Transition.rightToLeft,
    ),
  ];
}
