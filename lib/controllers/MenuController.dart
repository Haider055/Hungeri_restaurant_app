import 'package:get/get.dart';
import '../models/menu_item_model.dart';
import '../services/api_service.dart';

class MenuController extends GetxController {
  final _api = ApiService.instance;

  final String outletId = Get.arguments as String;

  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;
  final RxList<MenuCategoryModel> categories = <MenuCategoryModel>[].obs;
  final RxSet<String> savingItemIds = <String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    fetchMenu();
  }

  Future<void> fetchMenu() async {
    isLoading.value = true;
    error.value = '';
    try {
      final res = await _api.get('/outlets/$outletId/menu');
      categories.value = _parseCategories(res['data']);
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (e) {
      error.value = 'Something went wrong. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  List<MenuCategoryModel> _parseCategories(dynamic data) {
    List<dynamic> rawList;
    if (data is List) {
      rawList = data;
    } else if (data is Map<String, dynamic>) {
      rawList = (data['sections'] ??
          data['categories'] ??
          data['menu'] ??
          data['items'] ??
          const []) as List;
    } else {
      rawList = const [];
    }

    final first = rawList.isNotEmpty ? rawList.first : null;
    final looksLikeCategories = first is Map<String, dynamic> &&
        (first['items'] is List ||
            first['dishes'] is List ||
            first['products'] is List ||
            first['menu_items'] is List);

    if (looksLikeCategories) {
      return rawList.whereType<Map<String, dynamic>>().map((c) {
        final itemsJson = (c['items'] ??
            c['dishes'] ??
            c['products'] ??
            c['menu_items'] ??
            const []) as List;
        return MenuCategoryModel(
          id: (c['id'] ?? c['name'] ?? '').toString(),
          name: c['name'] ?? c['title'] ?? 'Menu',
          items: itemsJson
              .whereType<Map<String, dynamic>>()
              .map(MenuItemModel.fromJson)
              .toList(),
        );
      }).toList();
    }

    final flatItems = rawList
        .whereType<Map<String, dynamic>>()
        .map(MenuItemModel.fromJson)
        .toList();
    final grouped = <String, List<MenuItemModel>>{};
    for (final item in flatItems) {
      final key = (item.category == null || item.category!.isEmpty)
          ? 'Menu'
          : item.category!;
      grouped.putIfAbsent(key, () => []).add(item);
    }
    return grouped.entries
        .map((e) => MenuCategoryModel(id: e.key, name: e.key, items: e.value))
        .toList();
  }

  /// Hungeri edits the menu (the server refuses `menu.manage` to every
  /// restaurant role). What a restaurant changes is what's on sale: a dish, one
  /// size of it, or many dishes at once. Off can be timed: [minutes] is 30, 60,
  /// 120 or 240, or null for "until I switch it back on". Flips at once; flips
  /// back if refused.
  ///
  /// POST /vendor/outlets/{outlet}/menu/items/{item}/availability
  Future<void> setAvailability(MenuItemModel item, bool available,
      {int? minutes}) async {
    if (savingItemIds.contains(item.id)) return;
    _replace(item.copyWith(isAvailable: available, clearAvailableAgain: true));
    await _saveDish(item, '/menu/items/${item.id}/availability', available,
        minutes: minutes, offUntil: _after(minutes));
  }

  /// POST .../menu/items/{item}/variants/{variant}/availability
  Future<void> setVariantAvailability(
          MenuItemModel item, MenuVariantModel size, bool available,
          {int? minutes}) =>
      _saveDish(item,
          '/menu/items/${item.id}/variants/${size.id}/availability', available,
          minutes: minutes);

  DateTime? _after(int? minutes) =>
      minutes == null ? null : DateTime.now().add(Duration(minutes: minutes));

  Future<void> _saveDish(MenuItemModel item, String path, bool available,
      {int? minutes, DateTime? offUntil}) async {
    if (savingItemIds.contains(item.id)) return;
    savingItemIds.add(item.id);
    try {
      final res = await _api.post('/outlets/$outletId$path', {
        'available': available,
        if (!available && minutes != null) 'minutes': minutes,
      });
      // Writes return the whole dish: keep the server's version.
      final data = res is Map ? res['data'] : null;
      if (data is Map) {
        final fresh = MenuItemModel.fromJson(data.cast<String, dynamic>());
        // A single dish comes without is_served_now, and without the time it
        // comes back as a timestamp, so keep what we know.
        _replace(fresh.copyWith(
          isServedNow: item.isServedNow,
          availableAgainAt: !fresh.isAvailable && !available ? offUntil : null,
        ));
      }
    } on ApiException catch (e) {
      _replace(item);
      Get.snackbar("Couldn't update ${item.name}",
          e.statusCode == 403 ? "Your role can't change the menu." : e.message,
          snackPosition: SnackPosition.BOTTOM);
    } catch (_) {
      _replace(item);
      Get.snackbar("Couldn't update ${item.name}",
          'Something went wrong. Please try again.',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      savingItemIds.remove(item.id);
    }
  }

  // ── Finding and picking dishes ──────────────────────────────────────

  final RxString query = ''.obs;
  final RxBool isSelecting = false.obs;
  final RxBool isBulkSaving = false.obs;
  final RxSet<String> selectedIds = <String>{}.obs;

  /// Sections with the dishes that match the search box.
  List<MenuCategoryModel> get visible {
    final q = query.value.trim().toLowerCase();
    return [
      for (final c in categories)
        if (c.items.any((i) => i.name.toLowerCase().contains(q)))
          MenuCategoryModel(id: c.id, name: c.name, items: [
            for (final i in c.items)
              if (i.name.toLowerCase().contains(q)) i,
          ]),
    ];
  }

  void toggleSelected(String id) =>
      selectedIds.contains(id) ? selectedIds.remove(id) : selectedIds.add(id);

  void setSelecting(bool on) {
    isSelecting.value = on;
    selectedIds.clear();
  }

  /// POST .../menu/availability: up to 200 dishes in one request.
  Future<void> setSelectedAvailability(bool available, {int? minutes}) async {
    if (isBulkSaving.value || selectedIds.isEmpty) return;
    isBulkSaving.value = true;
    final ids = selectedIds.toList();
    try {
      for (var i = 0; i < ids.length; i += 200) {
        await _api.post('/outlets/$outletId/menu/availability', {
          'items': ids.skip(i).take(200).toList(),
          'available': available,
          if (!available && minutes != null) 'minutes': minutes,
        });
      }
      final n = ids.length;
      Get.snackbar('Done',
          '$n ${n == 1 ? 'dish' : 'dishes'} ${available ? 'back on sale' : 'switched off'}.',
          snackPosition: SnackPosition.BOTTOM);
      setSelecting(false);
    } on ApiException catch (e) {
      Get.snackbar("Couldn't update the menu", e.message,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isBulkSaving.value = false;
      await fetchMenu();
    }
  }

  /// A dish can be listed in several sections: update it in all of them.
  void _replace(MenuItemModel updated) {
    for (var c = 0; c < categories.length; c++) {
      final cat = categories[c];
      if (!cat.items.any((i) => i.id == updated.id)) continue;
      categories[c] = MenuCategoryModel(id: cat.id, name: cat.name, items: [
        for (final i in cat.items) i.id == updated.id ? updated : i,
      ]);
    }
  }
}
