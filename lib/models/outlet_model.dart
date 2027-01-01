import '../utils/formatters.dart';
import 'payout_model.dart';

class OutletToday {
  final int orders;
  final int delivered;
  final int rejected;
  final double gross;
  final double youEarn;

  const OutletToday({
    required this.orders,
    required this.delivered,
    required this.rejected,
    required this.gross,
    required this.youEarn,
  });

  factory OutletToday.fromJson(Map<String, dynamic>? j) => OutletToday(
        orders: j?['orders'] ?? 0,
        delivered: j?['delivered'] ?? 0,
        rejected: j?['rejected'] ?? 0,
        gross: parseMoney(j?['gross']) ?? 0,
        youEarn: parseMoney(j?['you_earn']) ?? 0,
      );
}

class OutletNow {
  final int awaitingResponse;
  final int inProgress;

  const OutletNow({required this.awaitingResponse, required this.inProgress});

  factory OutletNow.fromJson(Map<String, dynamic>? j) => OutletNow(
        awaitingResponse: j?['awaiting_response'] ?? 0,
        inProgress: j?['in_progress'] ?? 0,
      );
}

class OutletRating {
  final double? average;
  final int count;
  final int unanswered;

  const OutletRating(
      {this.average, required this.count, required this.unanswered});

  factory OutletRating.fromJson(Map<String, dynamic>? j) => OutletRating(
        average: (j?['average'] as num?)?.toDouble(),
        count: j?['count'] ?? 0,
        unanswered: j?['unanswered'] ?? 0,
      );
}

class OutletAttention {
  final int soldOutDishes;
  final int menuItems;
  final int unansweredReviews;
  final int runningPromotions;

  const OutletAttention({
    required this.soldOutDishes,
    required this.menuItems,
    required this.unansweredReviews,
    required this.runningPromotions,
  });

  factory OutletAttention.fromJson(Map<String, dynamic>? j) => OutletAttention(
        soldOutDishes: j?['sold_out_dishes'] ?? 0,
        menuItems: j?['menu_items'] ?? 0,
        unansweredReviews: j?['unanswered_reviews'] ?? 0,
        runningPromotions: j?['running_promotions'] ?? 0,
      );
}

class OutletModel {
  final String id;
  final String name;
  final String status;
  final String role;
  final List<String> abilities;
  final bool visible;
  final OutletToday today;
  final OutletNow now;
  final OutletRating rating;
  final OutletAttention attention;
  final bool isOpen;
  final String? closedReason;
  final String currency;
  final List<dynamic> liveOrders;

  /// Only sent to people who may see money (finance.view).
  final LastPayout? lastPayout;

  const OutletModel({
    required this.id,
    required this.name,
    required this.status,
    required this.role,
    required this.abilities,
    required this.visible,
    required this.today,
    required this.now,
    required this.rating,
    required this.attention,
    required this.isOpen,
    this.closedReason,
    required this.currency,
    this.liveOrders = const [],
    this.lastPayout,
  });

  bool get isLive => status == 'live';

  /// Navigation comes from the outlet's abilities, not the role name
  /// (Operations API §1). Older payloads without abilities: owner only.
  bool can(String ability) =>
      abilities.isNotEmpty ? abilities.contains(ability) : role == 'owner';

  /// Settings, profile, branding and go-live: owners only.
  bool get canManageOutlet => can('outlet.manage');

  factory OutletModel.fromJson(Map<String, dynamic> j) => OutletModel(
        id: j['id'].toString(),
        name: j['name'] ?? '',
        status: j['status'] ?? '',
        role: (j['my_role'] ?? j['role'] ?? '').toString(),
        abilities: (j['abilities'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        visible: j['visible'] == true,
        today: OutletToday.fromJson(j['today'] as Map<String, dynamic>?),
        now: OutletNow.fromJson(j['now'] as Map<String, dynamic>?),
        rating: OutletRating.fromJson(j['rating'] as Map<String, dynamic>?),
        attention:
            OutletAttention.fromJson(j['attention'] as Map<String, dynamic>?),
        isOpen: j['is_open'] == true,
        closedReason: j['closed_reason'],
        currency: j['currency'] ?? '',
        liveOrders: j['live_orders'] as List<dynamic>? ?? const [],
        lastPayout: j['last_payout'] is Map
            ? LastPayout.fromJson(
                (j['last_payout'] as Map).cast<String, dynamic>())
            : null,
      );
}
