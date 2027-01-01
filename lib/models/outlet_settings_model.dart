/// GET /vendor/outlets/{outlet}/settings, keyed as PUT takes it back.
class OutletSettings {
  final Map<String, dynamic> raw;
  const OutletSettings(this.raw);

  String text(String key) => raw[key]?.toString() ?? '';

  /// 60.0 -> "60"
  String number(String key) {
    final v = num.tryParse(text(key));
    if (v == null) return '';
    return v == v.roundToDouble() ? '${v.toInt()}' : '$v';
  }

  List<String> get cuisines => raw['cuisines'] is List
      ? (raw['cuisines'] as List).map((e) => '$e').toList()
      : const [];

  bool get autoAccept => raw['auto_accept_orders'] == true;
  String get defaultRadius => number('delivery_radius_default_km');
  String? get logoUrl => raw['logo_url']?.toString();
  String? get coverUrl => raw['cover_url']?.toString();
}
