import 'dart:async';

import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../models/order_model.dart';
import '../services/order_service.dart';
import 'load_controller.dart';

/// Every order this outlet ever had, newest first, with the portal's filters.
class OrderHistoryController extends PagedController<OrderModel> {
  OrderHistoryController(this.outletId);
  final String outletId;

  final RxString query = ''.obs;
  final RxnString status = RxnString();
  final RxnString type = RxnString();
  final Rxn<DateTime> from = Rxn<DateTime>();
  final Rxn<DateTime> to = Rxn<DateTime>();

  Timer? _typing;

  @override
  void onClose() {
    _typing?.cancel();
    super.onClose();
  }

  void search(String text) {
    query.value = text.trim();
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 400), load);
  }

  void setStatus(String? value) {
    status.value = value;
    load();
  }

  void setType(String? value) {
    type.value = value;
    load();
  }

  void setDates(DateTime? first, DateTime? last) {
    from.value = first;
    to.value = last;
    load();
  }

  @override
  Future<Paged<OrderModel>> fetchPage(int page) {
    String? day(DateTime? d) =>
        d == null ? null : DateFormat('yyyy-MM-dd').format(d);
    return OrderService.instance.history(outletId, page: page, filters: {
      'q': query.value,
      'status': status.value,
      'type': type.value,
      'from': day(from.value),
      'to': day(to.value),
    });
  }
}
