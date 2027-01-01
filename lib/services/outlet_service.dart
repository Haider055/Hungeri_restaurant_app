import '../controllers/load_controller.dart' show Paged;
import '../models/payout_model.dart';
import '../models/promotion_model.dart';
import '../models/report_model.dart';
import '../models/review_model.dart';
import 'api_service.dart';

/// Running one outlet: money, reviews and deals. All under
/// /vendor/outlets/{outlet}.
class OutletService {
  OutletService._();
  static final OutletService instance = OutletService._();

  final _api = ApiService.instance;

  String _query(Map<String, Object?> values) {
    final kept = {
      for (final e in values.entries)
        if (e.value != null) e.key: '${e.value}',
    };
    return kept.isEmpty ? '' : '?${Uri(queryParameters: kept).query}';
  }

  Map<String, dynamic> _map(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  Map<String, dynamic> _data(dynamic res) {
    final data = res is Map ? res['data'] : null;
    if (data is Map) return data.cast<String, dynamic>();
    throw ApiException('Invalid server response.', statusCode: 0);
  }

  // ── Money (finance.view, reports.view) ────────────────────────────────

  /// GET /payouts: the running week, and the weekly statements.
  Future<(RunningWeek?, Paged<PayoutModel>)> payouts(String outletId,
      {String? status, int page = 1}) async {
    final res = await _api
        .get('/outlets/$outletId/payouts${_query({'status': status, 'page': page})}');
    final data = _data(res);
    return (
      data['current_period'] is Map
          ? RunningWeek.fromJson(_map(data['current_period']))
          : null,
      Paged.fromJson(res, PayoutModel.fromJson, list: data['statements']),
    );
  }

  Future<PayoutModel> payout(String outletId, String id) async =>
      PayoutModel.fromJson(
          _data(await _api.get('/outlets/$outletId/payouts/$id')));

  /// GET /reports: the last [days], or [from] to [to] as yyyy-MM-dd.
  Future<ReportModel> report(String outletId,
          {int? days, String? from, String? to}) async =>
      ReportModel.fromJson(_data(await _api.get(
          '/outlets/$outletId/reports${_query({'days': days, 'from': from, 'to': to})}')));

  // ── Reviews (reviews.reply) ───────────────────────────────────────────

  Future<(ReviewSummary, Paged<ReviewModel>)> reviews(String outletId,
      {int? rating, String? answered, int page = 1}) async {
    final res = await _api.get('/outlets/$outletId/reviews${_query({
          'rating': rating,
          'answered': answered,
          'page': page,
        })}');
    return (
      ReviewSummary.fromJson(_map(res is Map ? res['summary'] : null)),
      Paged.fromJson(res, ReviewModel.fromJson),
    );
  }

  /// One reply per review, and it can't be edited afterwards.
  Future<void> replyToReview(String outletId, String id, String reply) =>
      _api.post('/outlets/$outletId/reviews/$id/reply', {'reply': reply});

  // ── Deals (promotions.manage) ─────────────────────────────────────────

  Future<List<PromotionModel>> promotions(String outletId) async =>
      Paged.fromJson(await _api.get('/outlets/$outletId/promotions'),
              PromotionModel.fromJson)
          .items;

  Future<void> savePromotion(String outletId, Map<String, dynamic> body,
      {String? id}) async {
    final base = '/outlets/$outletId/promotions';
    id == null
        ? await _api.post(base, body)
        : await _api.put('$base/$id', body);
  }

  Future<void> togglePromotion(String outletId, String id) =>
      _api.post('/outlets/$outletId/promotions/$id/toggle', {});

  Future<void> deletePromotion(String outletId, String id) =>
      _api.delete('/outlets/$outletId/promotions/$id');
}
