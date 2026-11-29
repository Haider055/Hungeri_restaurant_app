import '../utils/formatters.dart';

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
  });

  bool get hasDiscount => discountPrice != null && discountPrice! < price;
  bool get isOutOfStock => stock != null && stock! <= 0;

  MenuItemModel copyWith({bool? isAvailable, bool clearAvailableAgain = false}) =>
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
        availableAgainAt: clearAvailableAgain ? null : availableAgainAt,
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
