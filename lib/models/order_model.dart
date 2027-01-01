import '../utils/formatters.dart';

/// Order statuses as sent by the API (see "Events and payloads" in the
/// realtime doc). Anything we do not recognise maps to [unknown] so a new
/// server-side status never crashes the app.
enum OrderStatus {
  pending('pending'),
  accepted('accepted'),
  preparing('preparing'),
  ready('ready'),
  pickedUp('picked_up'),
  delivered('delivered'),
  rejected('rejected'),
  cancelled('cancelled'),
  unknown('unknown');

  final String api;
  const OrderStatus(this.api);

  static OrderStatus fromApi(String? value) => OrderStatus.values.firstWhere(
        (s) => s.api == value,
        orElse: () => OrderStatus.unknown,
      );

  bool get isNew => this == pending;
  bool get isActive =>
      this == accepted || this == preparing || this == ready || this == pickedUp;
  bool get isFinished =>
      this == delivered || this == rejected || this == cancelled;
}

/// Route argument for the order detail screen.
class OrderRef {
  final String outletId;
  final String orderId;
  const OrderRef({required this.outletId, required this.orderId});
}

/// What the reject / cancel dialog returns: `reason` plus an optional note.
class ReasonChoice {
  final String reason;
  final String? note;
  const ReasonChoice(this.reason, [this.note]);
}

/// The next step the restaurant can move an order to.
class OrderStep {
  final OrderStatus to;
  final String label;

  /// Shown but not tappable: a delivery waiting for a Hungeri rider to take
  /// it can't start cooking yet.
  final bool waiting;

  const OrderStep(this.to, this.label, {this.waiting = false});
}

class OrderItemModel {
  final String name;
  final int qty;
  final double unitPrice; // rupees
  final double total; // rupees
  final String? notes;
  final List<String> options;

  /// The size sold ("Large"), for a dish sold in sizes. The kitchen needs it.
  final String? variant;

  const OrderItemModel({
    required this.name,
    this.variant,
    required this.qty,
    required this.unitPrice,
    required this.total,
    this.notes,
    this.options = const [],
  });

  /// "Fajita Pizza (Large)". Older orders carry the size in the name itself.
  String get title =>
      variant == null || name.contains('($variant)') ? name : '$name ($variant)';

  factory OrderItemModel.fromJson(Map<String, dynamic> j) {
    final qty = _int(j['quantity'] ?? j['qty']) ?? 1;
    final unit = parseMoney(j['unit_price'] ?? j['price']) ?? 0;
    final rawOptions = j['options'] ?? j['addons'] ?? j['modifiers'];
    return OrderItemModel(
      name: _str(j['name'] ??
              j['dish_name'] ??
              _map(j['menu_item'])?['name'] ??
              _map(j['dish'])?['name']) ??
          'Item',
      variant: _str(j['variant'] ?? j['variant_name']),
      qty: qty,
      unitPrice: unit,
      total: parseMoney(j['total'] ?? j['line_total'] ?? j['subtotal']) ??
          unit * qty,
      notes: _str(j['notes'] ?? j['instructions'] ?? j['special_instructions']),
      options: rawOptions is List
          ? rawOptions
              .map((o) => o is Map ? _str(o['name'] ?? o['title']) : _str(o))
              .whereType<String>()
              .toList()
          : const [],
    );
  }
}

/// One line of the order's history, as the server words it.
class OrderEventModel {
  final String description;
  final String? note;
  final DateTime? at;
  const OrderEventModel({required this.description, this.note, this.at});

  factory OrderEventModel.fromJson(Map<String, dynamic> j) => OrderEventModel(
        description: _str(j['description']) ?? titleCase(_str(j['to']) ?? ''),
        note: _str(j['note']),
        at: _date(j['at']),
      );
}

class OrderModel {
  final String id;
  final String code;
  final OrderStatus status;
  final OrderStatus? previousStatus;
  final String type; // delivery, pickup, ...
  final String currency;

  // Amounts in rupees
  final double total;
  final double? subtotal;
  final double? deliveryFee;
  final double? packagingFee;
  final double? platformFee;
  final double? discount;
  final double? tax;
  final double? commission; // commission_amount
  final double? youEarn; // food + packaging, less commission

  // Percentage points, not money: 15 means 15%.
  final double? commissionRate;
  final double? taxPercent;

  /// The server's own label for [status] ("New", "Accepted", ...).
  final String? statusLabel;
  final bool? isActiveFlag; // is_active

  /// Kitchen strip: how long this ticket has been sitting, and whether it
  /// has passed its promise. Both worked out by the server at fetch time.
  final int? waitingMinutes;
  final bool isLate;

  final DateTime placedAt;
  final DateTime? promisedAt;
  final String? customerName;
  final String? customerPhone;
  final String? address;
  final String? notes;
  final String? paymentMethod;
  final String? paymentStatus; // pending, paid, ...
  final bool isFinal;
  final bool isScheduled;
  final DateTime? scheduledFor;
  final int? preparationMinutes;

  /// What this restaurant may move the order to right now (Operations API
  /// §2). Null when the API didn't send it.
  final List<OrderStatus>? allowedNext;

  /// Whose step it is when the kitchen has none: "rider" (to accept the
  /// delivery), "pickup" (rider to collect) or "delivery" (rider on the way).
  final String? waitingFor;
  final String? cancelledBy; // vendor, customer, admin, platform
  final String? cancellationReason; // the readable reason
  final String? cancellationNote;

  /// The food went out and came back: refused, or nobody found.
  final bool deliveryFailed;
  final List<OrderEventModel> events;
  final int? reviewRating;
  final String? reviewComment;
  final DateTime? acceptedAt;
  final DateTime? readyAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final List<OrderItemModel> items;
  final int? itemCount;
  final String? riderName;
  final String? riderPhone;
  final String? restaurantName;

  const OrderModel({
    required this.id,
    required this.code,
    required this.status,
    this.previousStatus,
    required this.type,
    required this.currency,
    required this.total,
    this.subtotal,
    this.deliveryFee,
    this.packagingFee,
    this.platformFee,
    this.discount,
    this.tax,
    this.commission,
    this.youEarn,
    this.commissionRate,
    this.taxPercent,
    this.statusLabel,
    this.isActiveFlag,
    this.waitingMinutes,
    this.isLate = false,
    required this.placedAt,
    this.promisedAt,
    this.customerName,
    this.customerPhone,
    this.address,
    this.notes,
    this.paymentMethod,
    this.paymentStatus,
    this.isFinal = false,
    this.isScheduled = false,
    this.scheduledFor,
    this.preparationMinutes,
    this.allowedNext,
    this.waitingFor,
    this.cancelledBy,
    this.cancellationReason,
    this.cancellationNote,
    this.deliveryFailed = false,
    this.events = const [],
    this.reviewRating,
    this.reviewComment,
    this.acceptedAt,
    this.readyAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.cancelledAt,
    this.items = const [],
    this.itemCount,
    this.riderName,
    this.riderPhone,
    this.restaurantName,
  });

  bool get isDelivery => type == 'delivery';

  /// Board tabs. An unrecognised status falls back on the server's
  /// is_active / is_final.
  bool get inActiveTab =>
      status.isActive ||
      (status == OrderStatus.unknown && (isActiveFlag ?? !isFinal));
  bool get inPastTab =>
      status.isFinished || (status == OrderStatus.unknown && isFinal);

  /// A restaurant can cancel up to `ready`.
  bool get canCancel =>
      allowedNext?.contains(OrderStatus.cancelled) ??
      (status == OrderStatus.accepted ||
          status == OrderStatus.preparing ||
          status == OrderStatus.ready);

  bool get isWaitingForRider => waitingFor == 'rider';

  /// Late by the server's word, or by the clock against promised_at.
  bool isLateAt(DateTime now) =>
      isLate || (promisedAt != null && promisedAt!.isBefore(now));

  bool get isCashToCollect =>
      paymentMethod == 'cash' && paymentStatus != 'paid';

  /// How long a new order has been waiting for an answer.
  int waitingMinutesAt(DateTime now) {
    final mins = now.difference(placedAt).inMinutes;
    return mins < 0 ? 0 : mins;
  }

  /// "your restaurant", "the customer" or "Hungeri".
  String? get cancelledByLabel => switch (cancelledBy) {
        null => null,
        'vendor' => 'your restaurant',
        'customer' => 'the customer',
        'rider' => 'the rider',
        _ => 'Hungeri',
      };

  String get displayCode => code.isNotEmpty ? code : id;

  int get totalItems =>
      items.isNotEmpty ? items.fold(0, (sum, i) => sum + i.qty) : itemCount ?? 0;

  /// The kitchen's next button. Comes from `allowed_next` (never a
  /// hard-coded sequence); pending orders get Accept / Reject instead.
  OrderStep? get nextStep {
    if (status.isNew) return null;
    OrderStatus? to;
    if (allowedNext != null) {
      for (final s in allowedNext!) {
        if (s.isActive || s == OrderStatus.delivered) {
          to = s;
          break;
        }
      }
    } else {
      // Older payloads without allowed_next: the documented flow. Riders
      // move deliveries on from `ready`.
      to = switch (status) {
        OrderStatus.accepted => OrderStatus.preparing,
        OrderStatus.preparing => OrderStatus.ready,
        OrderStatus.ready => isDelivery ? null : OrderStatus.pickedUp,
        OrderStatus.pickedUp => isDelivery ? null : OrderStatus.delivered,
        _ => null,
      };
      if (to == OrderStatus.preparing && isWaitingForRider) to = null;
    }
    if (to != null) return OrderStep(to, _stepLabel(to));
    if (isWaitingForRider) {
      return const OrderStep(OrderStatus.preparing, 'Waiting for a rider',
          waiting: true);
    }
    return null;
  }

  String _stepLabel(OrderStatus to) => switch (to) {
        OrderStatus.preparing => 'Start preparing',
        OrderStatus.ready => 'Mark ready',
        OrderStatus.pickedUp => 'Customer collected',
        OrderStatus.delivered => 'Complete order',
        _ => 'Mark ${titleCase(to.api)}',
      };

  factory OrderModel.fromJson(Map<String, dynamic> j) {
    final customer = _map(j['customer']) ?? _map(j['user']);
    final rider = _map(j['rider']);
    final payment = j['payment'];
    final rawItems = j['items'] ?? j['order_items'] ?? j['lines'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((e) => OrderItemModel.fromJson(e.cast<String, dynamic>()))
            .toList()
        : const <OrderItemModel>[];
    final prev = _str(j['previous_status']);

    return OrderModel(
      id: j['id'].toString(),
      code: _str(j['code']) ?? '',
      status: OrderStatus.fromApi(_str(j['status'])),
      previousStatus: prev == null ? null : OrderStatus.fromApi(prev),
      type: _str(j['type']) ?? 'delivery',
      currency: _str(j['currency_code'] ?? j['currency']) ?? 'PKR',
      total: parseMoney(j['total']) ?? 0,
      subtotal: parseMoney(j['subtotal']),
      deliveryFee: parseMoney(j['delivery_fee']),
      packagingFee: parseMoney(j['packaging_fee']),
      platformFee: parseMoney(j['platform_fee']),
      discount: parseMoney(j['discount_total'] ?? j['discount']),
      tax: parseMoney(j['tax_total'] ?? j['tax']),
      commission: parseMoney(j['commission_amount'] ?? j['commission']),
      youEarn: parseMoney(j['you_earn'] ?? j['vendor_earning']),
      commissionRate: _double(j['commission_rate']),
      taxPercent: _double(j['tax_percent']),
      statusLabel: _str(j['status_label']),
      isActiveFlag: j['is_active'] is bool ? j['is_active'] as bool : null,
      waitingMinutes: _int(j['waiting_minutes']),
      isLate: j['is_late'] == true,
      placedAt: _date(j['placed_at'] ?? j['created_at']) ?? DateTime.now(),
      promisedAt: _date(j['promised_at']),
      customerName: _str(customer?['name'] ?? j['customer_name']),
      customerPhone: _str(customer?['phone'] ?? j['customer_phone']),
      address: _address(j['address'] ?? j['delivery_address']),
      notes: _str(j['notes'] ?? j['instructions']),
      paymentMethod: _str(payment is Map
          ? payment['method']
          : j['payment_method'] ?? payment),
      paymentStatus: _str(payment is Map
          ? payment['status']
          : j['payment_status']),
      isFinal: j['is_final'] == true,
      isScheduled: j['is_scheduled'] == true,
      scheduledFor: _date(j['scheduled_for']),
      preparationMinutes: _int(j['prep_minutes'] ?? j['preparation_minutes']),
      allowedNext: j['allowed_next'] is List
          ? [
              for (final s in j['allowed_next'] as List)
                OrderStatus.fromApi(s?.toString())
            ]
          : null,
      waitingFor: _str(j['waiting_for']),
      cancelledBy: _str(j['cancelled_by']),
      cancellationReason: _str(j['cancellation_reason_label']) ??
          switch (_str(j['cancellation_reason'] ?? j['rejection_reason'])) {
            null => null,
            // A bare code; anything else is already words.
            final r when RegExp(r'^[a-z]+(_[a-z]+)*$').hasMatch(r) =>
              titleCase(r),
            final r => r,
          },
      cancellationNote: _str(j['cancellation_note']),
      deliveryFailed: j['delivery_failed'] == true,
      events: j['events'] is List
          ? (j['events'] as List)
              .whereType<Map>()
              .map((e) => OrderEventModel.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
      reviewRating: _int(_map(j['review'])?['rating']),
      reviewComment: _str(_map(j['review'])?['comment']),
      acceptedAt: _date(j['accepted_at']),
      readyAt: _date(j['ready_at']),
      pickedUpAt: _date(j['picked_up_at']),
      deliveredAt: _date(j['delivered_at']),
      cancelledAt: _date(j['cancelled_at']),
      items: items,
      itemCount: _int(j['items_count'] ?? j['item_count']),
      riderName: _str(rider?['name'] ?? j['rider_name']),
      riderPhone: _str(rider?['phone'] ?? j['rider_phone']),
      restaurantName: _str(_map(j['restaurant'])?['name']),
    );
  }
}

Map<String, dynamic>? _map(dynamic v) =>
    v is Map ? v.cast<String, dynamic>() : null;

String? _str(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

double? _double(dynamic v) =>
    v is num ? v.toDouble() : v is String ? double.tryParse(v.trim()) : null;

int? _int(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return num.tryParse(v)?.round();
  return null;
}

/// API times are UTC; show them in the device's local time.
DateTime? _date(dynamic v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

String? _address(dynamic v) {
  if (v is Map) {
    final direct = _str(v['formatted'] ?? v['address'] ?? v['full']);
    if (direct != null) return direct;
    final parts = [v['line1'], v['line2'], v['area'], v['city']]
        .map(_str)
        .whereType<String>();
    return parts.isEmpty ? null : parts.join(', ');
  }
  return _str(v);
}
