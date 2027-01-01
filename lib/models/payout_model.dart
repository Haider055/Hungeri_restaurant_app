import '../utils/formatters.dart';

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _amount(dynamic v) => parseMoney(v) ?? 0;
DateTime? _date(dynamic v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal();

/// The money lines a finished statement and the running week share.
class PayoutFigures {
  final int orders;
  final double gross;
  /// Delivery and platform fees, which were never the restaurant's.
  final double fees;

  /// All sales tax customers paid on these orders.
  final double tax;

  /// The part Hungeri kept to hand over itself.
  final double taxHeld;
  final double commission;

  /// Cash the restaurant took itself, for pickup orders.
  final double cashCollected;
  final double adjustments;

  /// Owed from an earlier statement (below zero) or to it.
  final double broughtForward;

  /// Below zero: the restaurant owes Hungeri.
  final double net;

  const PayoutFigures({
    required this.orders,
    required this.gross,
    required this.fees,
    required this.tax,
    required this.taxHeld,
    required this.commission,
    required this.cashCollected,
    required this.adjustments,
    required this.broughtForward,
    required this.net,
  });

  /// Sales tax inside the payout, which the restaurant deposits itself.
  double get taxToDeposit {
    final left = tax - taxHeld;
    return left > 0 ? left : 0;
  }

  factory PayoutFigures.fromJson(Map<String, dynamic> j) => PayoutFigures(
        orders: j['orders'] is List
            ? (j['orders'] as List).length
            : _int(j['orders']),
        gross: _amount(j['gross']),
        fees: _amount(j['fees']),
        tax: _amount(j['tax']),
        taxHeld: _amount(j['tax_held']),
        commission: _amount(j['commission']),
        cashCollected: _amount(j['cash_collected']),
        adjustments: _amount(j['adjustments']),
        broughtForward: _amount(j['brought_forward']),
        net: _amount(j['net_payable'] ?? j['expected_payout']),
      );
}

/// The week still being earned: it has no statement yet.
class RunningWeek {
  final DateTime? startsOn;
  final DateTime? endsOn;
  final PayoutFigures figures;
  const RunningWeek({this.startsOn, this.endsOn, required this.figures});

  factory RunningWeek.fromJson(Map<String, dynamic> j) => RunningWeek(
        startsOn: _date(j['starts_on']),
        endsOn: _date(j['ends_on']),
        figures: PayoutFigures.fromJson(j),
      );
}

class PayoutOrder {
  final String code;
  final DateTime? deliveredAt;
  final String paymentMethod;
  final double total;
  final double commission;
  final double youEarn;
  const PayoutOrder({
    required this.code,
    this.deliveredAt,
    required this.paymentMethod,
    required this.total,
    required this.commission,
    required this.youEarn,
  });

  factory PayoutOrder.fromJson(Map<String, dynamic> j) => PayoutOrder(
        code: (j['code'] ?? '').toString(),
        deliveredAt: _date(j['delivered_at']),
        paymentMethod: (j['payment_method'] ?? '').toString(),
        total: _amount(j['total']),
        commission: _amount(j['commission']),
        youEarn: _amount(j['you_earn']),
      );
}

/// One weekly statement.
class PayoutModel {
  final String id;
  final String period;
  final PayoutFigures figures;
  final String? adjustmentReason;
  final String status;
  final String statusLabel;
  final DateTime? paidAt;
  final String? reference;
  final List<PayoutOrder> orderList;

  const PayoutModel({
    required this.id,
    required this.period,
    required this.figures,
    this.adjustmentReason,
    required this.status,
    required this.statusLabel,
    this.paidAt,
    this.reference,
    this.orderList = const [],
  });

  bool get isPaid => status == 'paid';
  bool get isCarried => status == 'carried_forward';

  factory PayoutModel.fromJson(Map<String, dynamic> j) {
    final status = (j['status'] ?? '').toString();
    return PayoutModel(
      id: (j['id'] ?? '').toString(),
      period: (j['period'] ?? j['period_label'] ?? '').toString(),
      figures: PayoutFigures.fromJson(j),
      adjustmentReason: j['adjustment_reason']?.toString(),
      status: status,
      statusLabel: (j['status_label'] ?? titleCase(status)).toString(),
      paidAt: _date(j['paid_at']),
      reference: j['reference']?.toString(),
      // The list on the detail; only a count in the list of statements.
      orderList: j['orders'] is List
          ? (j['orders'] as List)
              .whereType<Map>()
              .map((e) => PayoutOrder.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
    );
  }
}

/// `last_payout` on an outlet in /vendor/me.
class LastPayout {
  final double net;
  final String currency;
  final String statusLabel;
  final String period;
  const LastPayout({
    required this.net,
    required this.currency,
    required this.statusLabel,
    required this.period,
  });

  factory LastPayout.fromJson(Map<String, dynamic> j) => LastPayout(
        net: _amount(j['net_payable']),
        currency: (j['currency'] ?? 'PKR').toString(),
        statusLabel:
            (j['status_label'] ?? titleCase('${j['status'] ?? ''}')).toString(),
        period: (j['period_label'] ?? '').toString(),
      );
}
