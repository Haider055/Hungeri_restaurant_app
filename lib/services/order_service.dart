import '../controllers/load_controller.dart' show Paged;
import '../models/order_model.dart';
import 'api_service.dart';

/// Partner-app order endpoints ("Hungeri — Restaurant App API", section 6),
/// all under /vendor/outlets/{outlet}/orders.
class OrderService {
  OrderService._();
  static final OrderService instance = OrderService._();

  final _api = ApiService.instance;

  String _base(String outletId) => '/outlets/$outletId/orders';

  /// The board: every open order (GET /orders/live) plus the most recent
  /// finished ones (GET /orders/history). Plain GET /orders is paginated, so
  /// a busy day could push open orders off its first page.
  Future<List<OrderModel>> list(String outletId) async {
    final results = await Future.wait([
      _api.get('${_base(outletId)}/live'),
      _api.get('${_base(outletId)}/history?per_page=30'),
    ]);
    final byId = <String, OrderModel>{};
    for (final res in results) {
      for (final o in _parseList(res)) {
        byId[o.id] ??= o; // live wins if an order is in both
      }
    }
    return byId.values.toList();
  }

  /// GET /orders/history: every order, newest first, a page at a time.
  Future<Paged<OrderModel>> history(String outletId,
      {int page = 1, Map<String, String?> filters = const {}}) async {
    final query = Uri(queryParameters: {
      for (final e in filters.entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
      'per_page': '25',
      'page': '$page',
    }).query;
    return Paged.fromJson(await _api.get('${_base(outletId)}/history?$query'),
        OrderModel.fromJson);
  }

  // GET /orders/{order}
  Future<OrderModel> show(String outletId, String orderId) async {
    final res = await _api.get('${_base(outletId)}/$orderId');
    return OrderModel.fromJson(_dataMap(res));
  }

  // POST /orders/{order}/accept { "prep_minutes": 20 }
  Future<OrderModel?> accept(String outletId, String orderId,
          {required int prepMinutes}) async =>
      _orderIn(await _api.post('${_base(outletId)}/$orderId/accept', {
        'prep_minutes': prepMinutes,
      }));

  // POST /orders/{order}/reject { "reason": "...", "note": null }
  Future<OrderModel?> reject(String outletId, String orderId,
          {required String reason, String? note}) async =>
      _orderIn(await _api.post('${_base(outletId)}/$orderId/reject',
          {'reason': reason, 'note': note}));

  // POST /orders/{order}/cancel { "reason": "...", "note": null }. Allowed up
  // to `ready`.
  Future<OrderModel?> cancel(String outletId, String orderId,
          {required String reason, String? note}) async =>
      _orderIn(await _api.post('${_base(outletId)}/$orderId/cancel',
          {'reason': reason, 'note': note}));

  // POST /orders/{order}/advance { "to": "preparing" }. Only a status in the
  // order's allowed_next is accepted; anything else is a 422 on `status`.
  Future<OrderModel?> advance(
          String outletId, String orderId, OrderStatus to) async =>
      _orderIn(await _api
          .post('${_base(outletId)}/$orderId/advance', {'to': to.api}));

  /// Writes return the whole order (API Reference §7); null if they didn't.
  OrderModel? _orderIn(dynamic res) {
    final data = res is Map ? res['data'] : null;
    return data is Map && data['id'] != null
        ? OrderModel.fromJson(data.cast<String, dynamic>())
        : null;
  }

  // Handles { data: [...] } and paginated { data: { data: [...] } }.
  List<OrderModel> _parseList(dynamic res) {
    final raw = res is Map ? res['data'] : res;
    final list = raw is Map ? (raw['data'] ?? raw['orders']) : raw;
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => OrderModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Map<String, dynamic> _dataMap(dynamic res) {
    final data = res is Map ? (res['data'] ?? res) : null;
    if (data is Map) return data.cast<String, dynamic>();
    throw ApiException('Invalid order response.', statusCode: 0);
  }
}
