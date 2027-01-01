import 'package:get/get.dart';

import '../models/review_model.dart';
import '../services/outlet_service.dart';
import 'load_controller.dart';

class ReviewsController extends PagedController<ReviewModel> {
  ReviewsController(this.outletId);
  final String outletId;

  final Rxn<ReviewSummary> summary = Rxn<ReviewSummary>();

  /// "no" (needs a reply), "yes", or null for all.
  final RxnString answered = RxnString();
  final RxnInt rating = RxnInt();

  void setAnswered(String? value) {
    answered.value = value;
    load();
  }

  void setRating(int? value) {
    rating.value = value;
    load();
  }

  @override
  Future<Paged<ReviewModel>> fetchPage(int page) async {
    final (total, reviews) = await OutletService.instance.reviews(outletId,
        rating: rating.value, answered: answered.value, page: page);
    summary.value = total;
    return reviews;
  }

  Future<bool> reply(ReviewModel review, String text) => save(() async {
        await OutletService.instance.replyToReview(outletId, review.id, text);
        final i = items.indexWhere((r) => r.id == review.id);
        if (i >= 0) items[i] = review.withReply(text);
      },
          success: 'Your reply is public now.',
          failure: 'Could not reply',
          close: true);
}
