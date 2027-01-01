/// An inbox item from `GET /notifications`, or the same shape pushed over
/// `private-users.{id}`: the item's data plus `id` and `type`.
class NotificationModel {
  final String id;
  final String type; // OrderCancelledByCustomer, OutletUpdated, ...
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime? createdAt;
  final DateTime? readAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    this.createdAt,
    this.readAt,
  });

  NotificationModel markedRead(DateTime at) => NotificationModel(
        id: id,
        type: type,
        title: title,
        body: body,
        data: data,
        createdAt: createdAt,
        readAt: at,
      );

  /// An order ended without the restaurant: stop cooking. OrderClosedByHungeri
  /// is one nobody answered, or a delivery that failed.
  bool get isOrderEnded => const {
        'OrderCancelledByCustomer',
        'OrderCancelledNoRider',
        'OrderClosedByHungeri',
      }.contains(type);

  String? get orderId => data['order_id']?.toString();
  String? get outletId => data['outlet_id']?.toString();

  factory NotificationModel.fromJson(Map<String, dynamic> j) {
    // Accept both the flattened shape and Laravel's { data: {...} } shape.
    final nested = j['data'];
    final data = <String, dynamic>{
      ...j,
      if (nested is Map) ...nested.cast<String, dynamic>(),
    }..remove('data');
    String short(dynamic t) => t.toString().split('\\').last;
    return NotificationModel(
      id: (j['id'] ?? '').toString(),
      type: short(data['type'] ?? ''),
      title: (data['title'] ?? '').toString(),
      body: (data['body'] ?? data['summary'] ?? '').toString(),
      data: data,
      createdAt: _date(j['created_at']),
      readAt: _date(j['read_at']),
    );
  }
}

DateTime? _date(dynamic v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;
