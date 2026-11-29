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

  /// The only change the restaurant makes to its menu: switching a dish on
  /// or off. Off can be timed: [minutes] is 30, 60, 120 or 240, or null for
  /// "until I switch it back on". Flips at once; flips back if refused.
  ///
  /// POST /vendor/outlets/{outlet}/menu/items/{item}/availability
  /// { "available": false, "minutes": 60 }   (API Reference §5)
  Future<void> setAvailability(MenuItemModel item, bool available,
      {int? minutes}) async {
    if (savingItemIds.contains(item.id)) return;
    savingItemIds.add(item.id);
    _replace(item.copyWith(isAvailable: available, clearAvailableAgain: true));
    try {
      final res = await _api.post(
        '/outlets/$outletId/menu/items/${item.id}/availability',
        {
          'available': available,
          if (!available && minutes != null) 'minutes': minutes,
        },
      );
      // Writes return the whole dish: keep the server's version.
      final data = res is Map ? res['data'] : null;
      if (data is Map) {
        // _replace finds the dish by id, so it stays in its section.
        _replace(MenuItemModel.fromJson(data.cast<String, dynamic>()));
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

  void _replace(MenuItemModel updated) {
    final catIndex =
        categories.indexWhere((c) => c.items.any((i) => i.id == updated.id));
    if (catIndex == -1) return;
    final cat = categories[catIndex];
    categories[catIndex] = MenuCategoryModel(
      id: cat.id,
      name: cat.name,
      items: [
        for (final i in cat.items) i.id == updated.id ? updated : i,
      ],
    );
  }
}
