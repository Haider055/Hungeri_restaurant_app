import '../models/promotion_model.dart';
import '../services/outlet_service.dart';
import 'load_controller.dart';

class PromotionsController extends LoadController<List<PromotionModel>> {
  PromotionsController(this.outletId);
  final String outletId;

  final _service = OutletService.instance;

  @override
  Future<List<PromotionModel>> fetchData() => _service.promotions(outletId);

  Future<bool> saveDeal(Map<String, dynamic> body, {String? id}) async {
    final saved = await save(
        () => _service.savePromotion(outletId, body, id: id),
        success: id == null ? 'Deal created.' : 'Deal updated.',
        close: true);
    if (saved) await load();
    return saved;
  }

  Future<void> toggle(PromotionModel deal) async {
    await save(() => _service.togglePromotion(outletId, deal.id),
        failure: 'Could not change the deal');
    await load();
  }

  Future<void> delete(PromotionModel deal) async {
    if (await save(() => _service.deletePromotion(outletId, deal.id),
        success: 'Deal deleted.', close: true, failure: 'Could not delete')) {
      await load();
    }
  }
}
