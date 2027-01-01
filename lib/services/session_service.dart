import 'package:get/get.dart';
import '../models/outlet_model.dart';
import '../models/user_model.dart';
import 'storage_service.dart';

class SessionService {
  SessionService._();
  static final SessionService instance = SessionService._();

  final _storage = StorageService.instance;
  final Rx<UserModel?> user = Rx<UserModel?>(null);

  bool get isLoggedIn => user.value != null;
  String get userName => user.value?.name ?? '';
  String get userPhone => user.value?.phone ?? '';
  String get userId => user.value?.id ?? '';

  /// One of the signed-in person's outlets, as /vendor/me last sent it.
  OutletModel? outlet(String id) {
    for (final o in user.value?.outlets ?? const <OutletModel>[]) {
      if (o.id == id) return o;
    }
    return null;
  }

  Future<void> loadFromStorage() async {
    final json = await _storage.getUser();
    if (json != null) user.value = UserModel.fromJson(json);
  }

  Future<void> saveUser(UserModel u) async {
    user.value = u;
    await _storage.setUser(u.toJson());
  }

  Future<void> clear() async {
    user.value = null;
    await _storage.clearAll();
  }
}
