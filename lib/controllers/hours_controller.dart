import 'package:get/get.dart';

import '../models/week_hours_model.dart';
import '../services/outlet_service.dart';
import 'load_controller.dart';

/// The week is edited here and sent in one go, as the API takes it.
class HoursController extends LoadController<WeekHours> {
  HoursController(this.outletId);
  final String outletId;

  final _service = OutletService.instance;
  final RxBool changed = false.obs;
  final RxList<Closure> closures = <Closure>[].obs;

  @override
  Future<WeekHours> fetchData() async {
    final (week, off) =
        await (_service.hours(outletId), _service.closures(outletId)).wait;
    closures.value = off.where((c) => !c.hasEnded).toList();
    changed.value = false;
    return week;
  }

  void setDay(DayHours day, List<Shift> shifts) =>
      _edit(data.value!.withDay(day.withShifts(shifts)));

  void useEveryDay(DayHours day) =>
      _edit(data.value!.withEveryDay(day.shifts));

  void _edit(WeekHours week) {
    data.value = week;
    changed.value = true;
  }

  Future<void> saveWeek() => save(() async {
        data.value = await _service.saveHours(outletId, data.value!);
        changed.value = false;
      }, success: 'Opening hours saved.');

  Future<void> addClosure(DateTime from, DateTime to, String reason) =>
      save(() async {
        await _service.addClosure(
            outletId, from, to, reason.isEmpty ? null : reason);
        await _reloadClosures();
      }, success: 'You are closed for that time.', close: true);

  Future<void> deleteClosure(Closure c) => save(() async {
        await _service.deleteClosure(outletId, c.id);
        await _reloadClosures();
      }, success: 'Removed.', failure: 'Could not remove');

  /// Leaves the week alone: it may hold unsaved changes.
  Future<void> _reloadClosures() async => closures.value =
      (await _service.closures(outletId)).where((c) => !c.hasEnded).toList();
}
