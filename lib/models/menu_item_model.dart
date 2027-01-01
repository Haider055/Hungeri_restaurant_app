import 'package:intl/intl.dart';

import '../utils/formatters.dart';

/// One size of a dish, with its own price and its own sold-out switch.
class MenuVariantModel {
  final String id;
  final String name;
  final double price;
  final bool isAvailable;
  const MenuVariantModel({
    required this.id,
    required this.name,
    required this.price,
    required this.isAvailable,
  });

  factory MenuVariantModel.fromJson(Map<String, dynamic> j) => MenuVariantModel(
        id: j['id'].toString(),
        name: (j['name'] ?? '').toString(),
        price: parseMoney(j['price']) ?? 0,
        isAvailable: _bool(j['is_available']) ?? true,
      );
}

class MenuItemModel {
  final String id;
  final String name;
  final String? description;
  final String? category;
  final String? image;
  final double price; // rupees
  final double? discountPrice;
  final int? stock;
  final bool isAvailable;

  /// When a dish switched off "for 30|60|120|240 minutes" comes back.
  final DateTime? availableAgainAt;

  /// The server's own line for a dish that can't be ordered.
  final String? availabilityNote;

  /// False outside the hours the dish or its section is served.
  final bool isServedNow;

  /// The dish is sold in several sizes, and [price] is the cheapest.
  final bool priceIsFrom;
  final List<MenuVariantModel> variants;

  const MenuItemModel({
    required this.id,
    required this.name,
    this.description,
    this.category,
    this.image,
    required this.price,
    this.discountPrice,
    this.stock,
    required this.isAvailable,
    this.availableAgainAt,
    this.availabilityNote,
    this.isServedNow = true,
    this.priceIsFrom = false,
    this.variants = const [],
  });

  bool get hasDiscount => discountPrice != null && discountPrice! < price;
  bool get isOutOfStock => stock != null && stock! <= 0;

  /// Under the switch. The server's "Back at 13:30" is in UTC, so the time is
  /// shown only when it came as a full timestamp.
  String get availabilityLabel {
    if (isAvailable) return isServedNow ? 'Available' : 'Not served now';
    if (availableAgainAt != null) {
      return 'Back at ${DateFormat('HH:mm').format(availableAgainAt!)}';
    }
    if (variants.isNotEmpty && variants.every((v) => !v.isAvailable)) {
      return 'All sizes off';
    }
    // "Available" here means the switch is on but it's outside serving hours.
    if (availabilityNote == 'Available') return 'Not served now';
    return (availabilityNote ?? '').startsWith('Back at')
        ? 'Off for now'
        : 'Sold out';
  }

  MenuItemModel copyWith(
          {bool? isAvailable,
          bool clearAvailableAgain = false,
          bool? isServedNow,
          DateTime? availableAgainAt}) =>
      MenuItemModel(
        id: id,
        name: name,
        description: description,
        category: category,
        image: image,
        price: price,
        discountPrice: discountPrice,
        stock: stock,
        isAvailable: isAvailable ?? this.isAvailable,
        availableAgainAt: clearAvailableAgain
            ? null
            : availableAgainAt ?? this.availableAgainAt,
        availabilityNote: availabilityNote,
        isServedNow: isServedNow ?? this.isServedNow,
        priceIsFrom: priceIsFrom,
        variants: variants,
      );

  factory MenuItemModel.fromJson(Map<String, dynamic> j) {
    final price = parseMoney(j['price']) ?? 0;
    // API Reference §5: `price` is what the customer pays; `compare_at_price`
    // is the struck-through "was" price.
    final compareAt = parseMoney(j['compare_at_price']);
    final hasCompare = compareAt != null && compareAt > price;
    final image = j['image'];
    final again = j['available_again_at'] ??
        j['unavailable_until'] ??
        j['available_at'];
    return MenuItemModel(
      id: j['id'].toString(),
      name: (j['name'] ?? '').toString(),
      description: j['description']?.toString(),
      category: (j['section'] is Map ? j['section']['name'] : j['category'])
          ?.toString(),
      image: (image is Map ? image['url'] : image ?? j['image_url'])
          ?.toString(),
      price: hasCompare ? compareAt : price,
      discountPrice: hasCompare
          ? price
          : parseMoney(j['discount_price'] ?? j['discounted_price']),
      stock: (j['stock'] as num?)?.toInt(),
      isAvailable: _bool(j['is_available'] ?? j['available']) ?? true,
      availableAgainAt:
          again is String ? DateTime.tryParse(again)?.toLocal() : null,
      availabilityNote: j['availability_note']?.toString(),
      isServedNow: _bool(j['is_served_now']) ?? true,
      priceIsFrom: j['price_is_from'] == true,
      variants: j['variants'] is List
          ? (j['variants'] as List)
              .whereType<Map>()
              .map((v) => MenuVariantModel.fromJson(v.cast<String, dynamic>()))
              .toList()
          : const [],
    );
  }
}

bool? _bool(dynamic v) => v is bool
    ? v
    : v is num
        ? v != 0
        : v is String
            ? (v == '1' || v.toLowerCase() == 'true')
            : null;

class MenuCategoryModel {
  final String id;
  final String name;
  final List<MenuItemModel> items;

  const MenuCategoryModel({
    required this.id,
    required this.name,
    required this.items,
  });
}
