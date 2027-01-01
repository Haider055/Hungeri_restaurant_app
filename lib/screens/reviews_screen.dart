import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/reviews_controller.dart';
import '../models/review_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class ReviewsScreen extends GetView<ReviewsController> {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Reviews'),
      body: PagedView<ReviewModel>(
        controller: controller,
        emptyIcon: Icons.star_outline_rounded,
        emptyLabel: 'No reviews here.',
        header: () {
          final s = controller.summary.value;
          if (s == null) return const [];
          return [
            _SummaryCard(s),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ChoiceBar<String?>(
                  options: const [
                    (null, 'All'),
                    ('no', 'Needs a reply'),
                    ('yes', 'Replied'),
                  ],
                  selected: controller.answered.value,
                  onSelected: controller.setAnswered,
                ),
                ChoiceBar<int?>(
                  options: const [
                    (null, 'Any stars'),
                    (5, '5 stars'),
                    (4, '4 stars'),
                    (3, '3 stars'),
                    (2, '2 stars'),
                    (1, '1 star'),
                  ],
                  selected: controller.rating.value,
                  onSelected: controller.setRating,
                ),
              ],
            ),
          ];
        },
        itemBuilder: (r) => _ReviewCard(review: r, controller: controller),
      ),
    );
  }
}

class Stars extends StatelessWidget {
  final int count;
  const Stars(this.count, {super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$count out of 5 stars',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(i <= count ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 18.sp, color: const Color(MyColors.primaryDeep)),
          ],
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  final ReviewSummary s;
  const _SummaryCard(this.s);

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Row(
        children: [
          Column(
            children: [
              Text(s.average?.toStringAsFixed(1) ?? '-', style: AppText.h1),
              Text('${s.count} review${s.count == 1 ? '' : 's'}',
                  style: AppText.caption),
            ],
          ),
          SizedBox(width: 20.w),
          Expanded(
            child: Column(
              children: [
                for (final MapEntry(key: stars, value: n) in s.perStar.entries)
                  Row(
                    children: [
                      SizedBox(
                          width: 14.w,
                          child: Text('$stars', style: AppText.caption)),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: s.count == 0 ? 0 : n / s.count,
                          minHeight: 6.h,
                          borderRadius: BorderRadius.circular(4.r),
                          color: const Color(MyColors.primaryDeep),
                          backgroundColor: const Color(MyColors.grey100),
                        ),
                      ),
                      SizedBox(
                          width: 34.w,
                          child: Text('$n',
                              textAlign: TextAlign.end,
                              style: AppText.caption)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final ReviewModel review;
  final ReviewsController controller;
  const _ReviewCard({required this.review, required this.controller});

  @override
  Widget build(BuildContext context) {
    final r = review;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(r.customer, style: AppText.bodyMid)),
              Stars(r.rating),
            ],
          ),
          Text(
              [
                if (r.orderCode != null) '#${r.orderCode}',
                if (r.createdAt != null) timeAgo(r.createdAt!),
              ].join(' · '),
              style: AppText.caption),
          if (r.comment != null) ...[
            SizedBox(height: 8.h),
            Text(r.comment!, style: AppText.body),
          ],
          if (r.items.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Wrap(
              spacing: 12.w,
              runSpacing: 4.h,
              children: [
                for (final i in r.items)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (i.liked != null) ...[
                        Icon(
                          i.liked!
                              ? Icons.thumb_up_alt_rounded
                              : Icons.thumb_down_alt_rounded,
                          size: 14.sp,
                          semanticLabel: i.liked! ? 'Liked' : 'Disliked',
                          color: Color(i.liked!
                              ? MyColors.success
                              : MyColors.error),
                        ),
                        SizedBox(width: 4.w),
                      ],
                      Flexible(child: Text(i.name, style: AppText.small)),
                    ],
                  ),
              ],
            ),
          ],
          if (r.photos.isNotEmpty) ...[
            SizedBox(height: 10.h),
            SizedBox(
              height: 72.w,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final url in r.photos)
                    Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: GestureDetector(
                        onTap: () => _showPhoto(url),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10.r),
                          child: CachedNetworkImage(
                            imageUrl: url,
                            width: 72.w,
                            height: 72.w,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                                width: 72.w,
                                color: const Color(MyColors.grey100),
                                child: const Icon(Icons.broken_image_outlined)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(height: 10.h),
          if (r.reply != null)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: const Color(MyColors.scaffold),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your reply', style: AppText.caption),
                  Text(r.reply!,
                      style: AppText.small
                          .copyWith(color: const Color(MyColors.base))),
                ],
              ),
            )
          else
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.reply_rounded, size: 18),
                label: const Text('Reply'),
                onPressed: () => Get.bottomSheet(
                  _ReplySheet(review: r, controller: controller),
                  backgroundColor: const Color(MyColors.surface),
                  isScrollControlled: true,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20.r))),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showPhoto(String url) => Get.dialog(Dialog(
        clipBehavior: Clip.antiAlias,
        child: InteractiveViewer(child: CachedNetworkImage(imageUrl: url)),
      ));
}

class _ReplySheet extends StatefulWidget {
  final ReviewModel review;
  final ReviewsController controller;
  const _ReplySheet({required this.review, required this.controller});

  @override
  State<_ReplySheet> createState() => _ReplySheetState();
}

class _ReplySheetState extends State<_ReplySheet> {
  final _text = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            16.w, 20.h, 16.w, 16.h + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reply to ${widget.review.customer}', style: AppText.h3),
              SizedBox(height: 10.h),
              AppField(
                label: 'Your reply',
                controller: _text,
                maxLength: 600,
                maxLines: 4,
                capitalization: TextCapitalization.sentences,
                helper: 'Everyone can read it, and it can’t be changed later.',
                validator: (t) => (t ?? '').trim().length < 2
                    ? 'Write at least 2 characters.'
                    : null,
              ),
              Obx(() => PrimaryButton(
                    label: 'Post reply',
                    busy: widget.controller.isSaving.value,
                    onPressed: () {
                      if (_form.currentState!.validate()) {
                        widget.controller
                            .reply(widget.review, _text.text.trim());
                      }
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
