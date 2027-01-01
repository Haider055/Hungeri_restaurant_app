import '../utils/formatters.dart';

int _int(dynamic v) => v is num ? v.toInt() : 0;

class ReportDay {
  final DateTime date;
  final int orders;
  final double gross;
  final double net;
  const ReportDay(
      {required this.date,
      required this.orders,
      required this.gross,
      required this.net});
}

class TopItem {
  final String name;
  final int units;
  final double revenue;
  const TopItem(this.name, this.units, this.revenue);
}

class LostOrders {
  final String label;
  final int count;
  const LostOrders(this.label, this.count);
}

/// GET /vendor/outlets/{outlet}/reports
class ReportModel {
  final DateTime? from;
  final DateTime? to;
  final String currency;
  final int orders;
  final int delivered;
  final double gross;
  final double commission;
  final double youEarn;
  final double averageBasket;
  final double averagePrepMinutes;

  /// Null when no orders came in, so there was nothing to accept.
  final double? acceptanceRate;
  final List<ReportDay> trend;
  final List<TopItem> topItems;
  final List<LostOrders> lost;

  const ReportModel({
    this.from,
    this.to,
    required this.currency,
    required this.orders,
    required this.delivered,
    required this.gross,
    required this.commission,
    required this.youEarn,
    required this.averageBasket,
    required this.averagePrepMinutes,
    this.acceptanceRate,
    required this.trend,
    required this.topItems,
    required this.lost,
  });

  factory ReportModel.fromJson(Map<String, dynamic> j) {
    final t = (j['totals'] as Map?)?.cast<String, dynamic>() ?? const {};
    Iterable<Map> rows(String key) =>
        j[key] is List ? (j[key] as List).whereType<Map>() : const [];
    return ReportModel(
      from: DateTime.tryParse('${j['from']}'),
      to: DateTime.tryParse('${j['to']}'),
      currency: (j['currency'] ?? 'PKR').toString(),
      orders: _int(t['orders']),
      delivered: _int(t['delivered']),
      gross: parseMoney(t['gross']) ?? 0,
      commission: parseMoney(t['commission']) ?? 0,
      youEarn: parseMoney(t['you_earn']) ?? 0,
      averageBasket: parseMoney(t['average_basket']) ?? 0,
      averagePrepMinutes: (t['average_prep_minutes'] as num?)?.toDouble() ?? 0,
      acceptanceRate: (t['acceptance_rate'] as num?)?.toDouble(),
      trend: [
        for (final d in rows('trend'))
          if (DateTime.tryParse('${d['date']}') case final date?)
            ReportDay(
              date: date,
              orders: _int(d['orders']),
              gross: parseMoney(d['gross']) ?? 0,
              net: parseMoney(d['net']) ?? 0,
            ),
      ],
      topItems: [
        for (final i in rows('top_items'))
          TopItem('${i['name'] ?? ''}', _int(i['units']),
              parseMoney(i['revenue']) ?? 0),
      ],
      lost: [
        for (final l in rows('lost_orders'))
          LostOrders('${l['label'] ?? 'Not recorded'}', _int(l['count'])),
      ],
    );
  }
}
