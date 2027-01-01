import 'package:get/get.dart';
import '../controllers/HomeController.dart';
import '../controllers/LoginController.dart';
import '../controllers/NotificationsController.dart';
import '../controllers/OrderDetailController.dart';
import '../controllers/MenuController.dart';
import '../controllers/OrdersController.dart';
import '../controllers/outlet_status_controller.dart';
import '../models/order_model.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<LoginController>(LoginController());
  }
}

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<HomeController>(HomeController());
    // Lives with the dashboard so the bell badge stays current.
    Get.put<NotificationsController>(NotificationsController());
  }
}

class MenuBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MenuController>(() => MenuController());
  }
}

class OrdersBinding extends Bindings {
  @override
  void dependencies() {
    // Read the outlet now: Get.arguments changes once another route is pushed.
    final outletId = Get.arguments as String;
    Get.lazyPut<OrdersController>(() => OrdersController(outletId));
    Get.lazyPut<OutletStatusController>(() => OutletStatusController(outletId));
  }
}

/// A screen about one outlet: its id is the route's argument.
class OutletBinding<T extends GetxController> extends Bindings {
  OutletBinding(this.create);
  final T Function(String outletId) create;

  @override
  void dependencies() {
    final outletId = Get.arguments as String;
    Get.lazyPut<T>(() => create(outletId));
  }
}

class OrderDetailBinding extends Bindings {
  @override
  void dependencies() {
    // Tagged per order so two detail screens never share a controller.
    Get.put<OrderDetailController>(OrderDetailController(),
        tag: (Get.arguments as OrderRef).orderId);
  }
}
