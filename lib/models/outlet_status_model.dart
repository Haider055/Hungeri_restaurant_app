/// GET /vendor/outlets/{outlet}/status: whether orders are coming in, and if
/// not, why and until when.
class OutletStatusModel {
  /// The switch as it stands. A pause whose timer ran out reads as on.
  final bool isAcceptingOrders;

  /// A customer can order right now.
  final bool isOpenNow;
  final String? closedReason;

  /// When it next opens by itself, or null when nothing will open it.
  final DateTime? nextOpeningAt;

  /// draft, live, paused, suspended or closed.
  final String status;

  const OutletStatusModel({
    required this.isAcceptingOrders,
    required this.isOpenNow,
    this.closedReason,
    this.nextOpeningAt,
    required this.status,
  });

  /// The switch only means something once the outlet is live.
  bool get canSwitch => status == 'live';

  factory OutletStatusModel.fromJson(Map<String, dynamic> j) =>
      OutletStatusModel(
        isAcceptingOrders: j['is_accepting_orders'] == true,
        isOpenNow: j['is_open_now'] == true,
        closedReason: j['closed_reason']?.toString(),
        nextOpeningAt:
            DateTime.tryParse(j['next_opening_at']?.toString() ?? '')
                ?.toLocal(),
        status: (j['status'] ?? '').toString(),
      );
}
