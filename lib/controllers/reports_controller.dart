import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../models/report_model.dart';
import '../services/outlet_service.dart';
import 'load_controller.dart';

class ReportsController extends LoadController<ReportModel> {
  ReportsController(this.outletId);
  final String outletId;

  /// 7, 14, 30 or 90; null while a picked range is on.
  final RxnInt days = RxnInt(7);
  DateTime? _from, _to;

  /// The bar that was tapped.
  final RxnInt pickedDay = RxnInt();

  void setDays(int? value) {
    if (value == null) return;
    days.value = value;
    _reload();
  }

  void setRange(DateTime from, DateTime to) {
    days.value = null;
    _from = from;
    _to = to;
    _reload();
  }

  void _reload() {
    pickedDay.value = null;
    data.value = null; // never show one period's numbers under another's name
    load();
  }

  int _asked = 0;

  @override
  Future<void> load() async {
    final mine = ++_asked;
    isLoading.value = true;
    ReportModel? got;
    final failed = await attempt(() async => got = await fetchData());
    if (mine != _asked) return; // a newer period was picked meanwhile
    error.value = failed ?? '';
    if (got != null) data.value = got;
    isLoading.value = false;
  }

  @override
  Future<ReportModel> fetchData() {
    final day = DateFormat('yyyy-MM-dd');
    return OutletService.instance.report(outletId,
        days: days.value,
        from: days.value == null ? day.format(_from!) : null,
        to: days.value == null ? day.format(_to!) : null);
  }
}
