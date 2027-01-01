import 'package:get/get.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart' show closeTop;

/// Runs API calls the same way on every screen: an expired session signs out,
/// a refusal becomes one readable line.
abstract class ApiController extends GetxController {
  /// Set while a save or delete is running, to disable its button.
  final RxBool isSaving = false.obs;

  /// Returns null when [call] worked, or what to tell the person.
  Future<String?> attempt(Future<void> Function() call) async {
    try {
      await call();
      return null;
    } on UnauthorizedException catch (e) {
      await AuthService.instance.signOut(remote: false);
      return e.message;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// A change the person asked for: one at a time, with a snackbar either way.
  /// Returns whether it was saved. [close] leaves the form it came from.
  Future<bool> save(
    Future<void> Function() call, {
    String? success,
    bool close = false,
    String failure = 'Could not save',
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    final error = await attempt(call);
    isSaving.value = false;
    if (error == null && close) closeTop();
    if (error != null) {
      Get.snackbar(failure, error, snackPosition: SnackPosition.BOTTOM);
    } else if (success != null) {
      Get.snackbar('Done', success, snackPosition: SnackPosition.BOTTOM);
    }
    return error == null;
  }
}

/// A screen that shows one thing fetched from the API.
abstract class LoadController<T> extends ApiController {
  final Rxn<T> data = Rxn<T>();
  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;

  Future<T> fetchData();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = await attempt(() async => data.value = await fetchData()) ?? '';
    isLoading.value = false;
  }
}

/// One page of a list, as the API sends it.
class Paged<T> {
  final List<T> items;
  final int page;
  final int lastPage;
  const Paged(this.items, {this.page = 1, this.lastPage = 1});

  /// `{ data: [...], meta: { current_page, last_page } }`
  factory Paged.fromJson(
    dynamic res,
    T Function(Map<String, dynamic>) parse, {
    dynamic list,
  }) {
    final raw = list ?? (res is Map ? res['data'] : null);
    final meta = res is Map && res['meta'] is Map ? res['meta'] as Map : const {};
    return Paged(
      raw is List
          ? raw
              .whereType<Map>()
              .map((e) => parse(e.cast<String, dynamic>()))
              .toList()
          : <T>[],
      page: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
    );
  }
}

/// A list that grows a page at a time.
abstract class PagedController<T> extends ApiController {
  final RxList<T> items = <T>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxString error = ''.obs;
  final RxBool hasMore = false.obs;

  int _page = 1;

  /// Bumped by every reload, so a slow answer to an old filter is dropped.
  int _generation = 0;

  Future<Paged<T>> fetchPage(int page);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final mine = ++_generation;
    isLoading.value = true;
    isLoadingMore.value = false;
    Paged<T>? got;
    final failed = await attempt(() async => got = await fetchPage(1));
    if (mine != _generation) return;
    error.value = failed ?? '';
    if (got != null) {
      items.value = got!.items;
      _page = got!.page;
      hasMore.value = got!.page < got!.lastPage;
    }
    isLoading.value = false;
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoadingMore.value || isLoading.value) return;
    final mine = _generation;
    isLoadingMore.value = true;
    Paged<T>? got;
    final failed = await attempt(() async => got = await fetchPage(_page + 1));
    if (mine != _generation) return;
    if (got != null) {
      items.addAll(got!.items);
      _page = got!.page;
      hasMore.value = got!.page < got!.lastPage;
    } else {
      Get.snackbar('Could not load more', failed ?? '',
          snackPosition: SnackPosition.BOTTOM);
    }
    isLoadingMore.value = false;
  }
}
