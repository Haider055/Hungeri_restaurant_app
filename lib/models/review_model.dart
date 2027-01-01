class ReviewItem {
  final String name;

  /// Null when the customer didn't say either way.
  final bool? liked;
  const ReviewItem(this.name, this.liked);
}

class ReviewModel {
  final String id;
  final int rating;
  final String? comment;
  final List<String> photos;
  final List<ReviewItem> items;
  final String customer;
  final String? orderCode;
  final String? reply;
  final DateTime? repliedAt;
  final DateTime? createdAt;

  const ReviewModel({
    required this.id,
    required this.rating,
    this.comment,
    this.photos = const [],
    this.items = const [],
    required this.customer,
    this.orderCode,
    this.reply,
    this.repliedAt,
    this.createdAt,
  });

  ReviewModel withReply(String text) => ReviewModel(
        id: id,
        rating: rating,
        comment: comment,
        photos: photos,
        items: items,
        customer: customer,
        orderCode: orderCode,
        reply: text,
        repliedAt: DateTime.now(),
        createdAt: createdAt,
      );

  factory ReviewModel.fromJson(Map<String, dynamic> j) {
    String? text(dynamic v) {
      final s = v?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    Iterable<Map> rows(String key) =>
        j[key] is List ? (j[key] as List).whereType<Map>() : const [];
    return ReviewModel(
      id: '${j['id']}',
      rating: (j['rating'] as num?)?.round() ?? 0,
      comment: text(j['comment']),
      photos: [
        for (final p in rows('photos'))
          if (text(p['url']) case final url?) url,
      ],
      items: [
        for (final i in rows('items'))
          ReviewItem('${i['name'] ?? ''}',
              i['liked'] is bool ? i['liked'] as bool : null),
      ],
      customer: text(j['customer']) ?? 'Customer',
      orderCode: text(j['order_code']),
      reply: text(j['reply']),
      repliedAt: DateTime.tryParse('${j['replied_at']}')?.toLocal(),
      createdAt: DateTime.tryParse('${j['created_at']}')?.toLocal(),
    );
  }
}

/// Every review the outlet has, whatever the list is filtered to.
class ReviewSummary {
  final double? average;
  final int count;

  /// Stars (5 to 1) to how many gave them.
  final Map<int, int> perStar;
  const ReviewSummary({this.average, required this.count, required this.perStar});

  factory ReviewSummary.fromJson(Map<String, dynamic> j) => ReviewSummary(
        average: (j['average'] as num?)?.toDouble(),
        count: (j['count'] as num?)?.toInt() ?? 0,
        perStar: {
          for (var s = 5; s >= 1; s--)
            s: j['per_star'] is Map
                ? ((j['per_star'] as Map)['$s'] as num?)?.toInt() ?? 0
                : 0,
        },
      );
}
