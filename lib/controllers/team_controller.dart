import 'package:get/get.dart';

import '../models/team_model.dart';
import '../services/outlet_service.dart';
import 'load_controller.dart';

class TeamController extends LoadController<Team> {
  TeamController(this.outletId);
  final String outletId;

  final _service = OutletService.instance;

  @override
  Future<Team> fetchData() => _service.team(outletId);

  Future<void> invite(Map<String, dynamic> body) async {
    String? message;
    final done = await save(
        () async => message = await _service.invite(outletId, body),
        failure: 'Could not invite',
        close: true);
    if (!done) return;
    Get.snackbar('Done', message ?? 'Invited.',
        snackPosition: SnackPosition.BOTTOM);
    await load();
  }

  Future<void> setRole(TeamMember m, String role) async {
    if (role == m.role) return;
    if (await save(() => _service.setRole(outletId, m.id, role),
        success: '${m.name} updated.')) {
      await load();
    }
  }

  Future<void> remove(TeamMember m) async {
    if (await save(() => _service.removeMember(outletId, m.id),
        success: '${m.name} no longer has access.',
        failure: 'Could not remove')) {
      await load();
    }
  }
}
