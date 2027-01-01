import 'dart:io';

import '../controllers/load_controller.dart' show Paged;
import '../models/outlet_settings_model.dart';
import '../models/payout_model.dart';
import '../models/promotion_model.dart';
import '../models/report_model.dart';
import '../models/review_model.dart';
import '../models/team_model.dart';
import '../models/week_hours_model.dart';
import 'api_service.dart';

/// Running one outlet: hours, settings, team, money, reviews and deals. All under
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

  // ── Opening hours and days off (hours.manage) ─────────────────────────

  Future<WeekHours> hours(String outletId) async =>
      WeekHours.fromJson(_data(await _api.get('/outlets/$outletId/hours')));

  /// Replaces the whole week.
  Future<WeekHours> saveHours(String outletId, WeekHours week) async =>
      WeekHours.fromJson(_data(
          await _api.put('/outlets/$outletId/hours', {'shifts': week.toShifts()})));

  Future<List<Closure>> closures(String outletId) async => Paged.fromJson(
          await _api.get('/outlets/$outletId/closures'), Closure.fromJson)
      .items;

  Future<void> addClosure(
          String outletId, DateTime from, DateTime to, String? reason) =>
      _api.post('/outlets/$outletId/closures', {
        'starts_at': from.toUtc().toIso8601String(),
        'ends_at': to.toUtc().toIso8601String(),
        'reason': reason,
      });

  Future<void> deleteClosure(String outletId, int id) =>
      _api.delete('/outlets/$outletId/closures/$id');

  // ── Settings and photos (outlet.manage) ───────────────────────────────

  Future<OutletSettings> settings(String outletId) async =>
      OutletSettings(_data(await _api.get('/outlets/$outletId/settings')));

  Future<OutletSettings> saveSettings(
          String outletId, Map<String, dynamic> body) async =>
      OutletSettings(
          _data(await _api.put('/outlets/$outletId/settings', body)));

  /// [kind] is "logo" or "cover" (the banner).
  Future<void> uploadPhoto(String outletId, String kind, File file) =>
      _api.multipart('POST', '/outlets/$outletId/branding',
          fileField: kind, file: file);

  Future<void> removePhoto(String outletId, String kind) =>
      _api.delete('/outlets/$outletId/branding/$kind');

  // ── Team (staff.manage) ───────────────────────────────────────────────

  Future<Team> team(String outletId) async =>
      Team.fromJson(_map(await _api.get('/outlets/$outletId/staff')));

  /// Returns the server's message: whether they can sign in already.
  Future<String?> invite(String outletId, Map<String, dynamic> body) async =>
      _map(await _api.post('/outlets/$outletId/staff', body))['message']
          ?.toString();

  Future<void> setRole(String outletId, String memberId, String role) =>
      _api.put('/outlets/$outletId/staff/$memberId', {'role': role});

  Future<void> removeMember(String outletId, String memberId) =>
      _api.delete('/outlets/$outletId/staff/$memberId');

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
