import 'package:get/get.dart';

import '../models/payout_model.dart';
import '../services/outlet_service.dart';
import 'load_controller.dart';

class PayoutsController extends PagedController<PayoutModel> {
  PayoutsController(this.outletId);
  final String outletId;

  final Rxn<RunningWeek> running = Rxn<RunningWeek>();
  final RxnString status = RxnString();

  void setStatus(String? value) {
    status.value = value;
    load();
  }

  @override
  Future<Paged<PayoutModel>> fetchPage(int page) async {
    final (week, statements) = await OutletService.instance
        .payouts(outletId, status: status.value, page: page);
    running.value = week;
    return statements;
  }
}

class PayoutDetailController extends LoadController<PayoutModel> {
  PayoutDetailController(this.outletId, this.payoutId);
  final String outletId;
  final String payoutId;

  @override
  Future<PayoutModel> fetchData() =>
      OutletService.instance.payout(outletId, payoutId);
}
