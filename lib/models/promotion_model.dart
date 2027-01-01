import '../utils/formatters.dart';

enum PromotionType {
  percentage('percentage', 'Percentage off'),
  fixedAmount('fixed_amount', 'Fixed amount off'),
  freeDelivery('free_delivery', 'Free delivery'),
  buyOneGetOne('buy_one_get_one', 'Buy one get one');

  const PromotionType(this.api, this.label);
  final String api;
  final String label;

  bool get needsValue => this == percentage || this == fixedAmount;

  static PromotionType? fromApi(String? s) {
    for (final t in values) {
      if (t.api == s) return t;
    }
    return null;
  }
}

class PromotionModel {
  final String id;
  final String name;

  /// Null for a type this version of the app doesn't know: shown, not edited.
  final PromotionType? type;
  final double? value;
  final String valueLabel;
  final String? code;
  final double minOrder;
  final double? maxDiscount;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? usageLimit;
  final int usageCount;
  final bool isActive;
  final bool isRunning;
  final String state;

  const PromotionModel({
    required this.id,
    required this.name,
    this.type,
    this.value,
    required this.valueLabel,
    this.code,
    this.minOrder = 0,
    this.maxDiscount,
    this.startsAt,
    this.endsAt,
    this.usageLimit,
    this.usageCount = 0,
    required this.isActive,
    required this.isRunning,
    required this.state,
  });

  /// "15% off", "Rs 100.0 off", "Free delivery".
  String get offer => type == PromotionType.fixedAmount && value != null
      ? '${money(value!)} off'
      : valueLabel.isNotEmpty
          ? valueLabel
          : type?.label ?? '';

  factory PromotionModel.fromJson(Map<String, dynamic> j) {
    final code = j['code']?.toString() ?? '';
    return PromotionModel(
      id: '${j['id']}',
      name: '${j['name'] ?? ''}',
      type: PromotionType.fromApi(j['type']?.toString()),
      value: parseMoney(j['value']),
      valueLabel: '${j['value_label'] ?? ''}',
      code: code.isEmpty ? null : code,
      minOrder: parseMoney(j['min_order_amount']) ?? 0,
      maxDiscount: parseMoney(j['max_discount_amount']),
      startsAt: DateTime.tryParse('${j['starts_at']}')?.toLocal(),
      endsAt: DateTime.tryParse('${j['ends_at']}')?.toLocal(),
      usageLimit: (j['usage_limit'] as num?)?.toInt(),
      usageCount: (j['usage_count'] as num?)?.toInt() ?? 0,
      isActive: j['is_active'] == true,
      isRunning: j['is_running'] == true,
      state: '${j['state'] ?? ''}',
    );
  }
}

/// What the form sends. A save replaces the whole deal, so every field goes,
/// empty ones as null.
Map<String, dynamic> promotionBody({
  required String name,
  required PromotionType type,
  double? value,
  String? code,
  double? minOrder,
  double? maxDiscount,
  DateTime? startsAt,
  DateTime? endsAt,
  int? usageLimit,
}) =>
    {
      'name': name,
      'type': type.api,
      'value': type.needsValue ? value : null,
      'code': code == null || code.isEmpty ? null : code,
      'min_order_amount': minOrder ?? 0,
      // The server refuses a cap on anything but a percentage. Null clears one
      // left over from before the type changed.
      'max_discount_amount':
          type == PromotionType.percentage ? maxDiscount : null,
      'starts_at': startsAt?.toUtc().toIso8601String(),
      'ends_at': endsAt?.toUtc().toIso8601String(),
      'usage_limit': usageLimit,
    };
