import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart' hide MenuController;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import '../controllers/MenuController.dart';
import '../models/menu_item_model.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/app_text_styles.dart';


class MenuScreen extends GetView<MenuController> {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: AppBar(
        backgroundColor: const Color(MyColors.scaffold),
        elevation: 0,
        title: Text('Menu', style: AppText.h3),
        iconTheme: const IconThemeData(color: Color(MyColors.base)),
      ),
      body: Obx(() {
        final isLoading = controller.isLoading.value;
        final error = controller.error.value;
        final categories =
            controller.categories.where((c) => c.items.isNotEmpty).toList();

        if (isLoading && categories.isEmpty) {
          return const _MenuSkeleton();
        }

        if (error.isNotEmpty && categories.isEmpty) {
          return _MenuErrorState(message: error, onRetry: controller.fetchMenu);
        }

        if (categories.isEmpty) {
          return const _MenuEmptyState();
        }

        return RefreshIndicator(
          color: const Color(MyColors.primary),
          onRefresh: controller.fetchMenu,
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
            itemCount: categories.length,
            itemBuilder: (_, i) => _CategorySection(category: categories[i]),
          ),
        );
      }),
    );
  }
}

class _CategorySection extends StatelessWidget {
  final MenuCategoryModel category;
  const _CategorySection({required this.category});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 22.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(category.name, style: AppText.h3),
          SizedBox(height: 10.h),
          ...category.items.map(
            (item) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: _MenuItemCard(item: item),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  final MenuItemModel item;
  const _MenuItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: item.isAvailable ? 1 : 0.6,
      child: _card(),
    );
  }

  Widget _card() {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: const Color(MyColors.surface),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(MyColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: SizedBox(
              width: 64.w,
              height: 64.w,
              child: item.image != null && item.image!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: item.image!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: const Color(MyColors.grey100)),
                      errorWidget: (_, __, ___) => Container(
                        color: const Color(MyColors.grey100),
                        alignment: Alignment.center,
                        child: Icon(Icons.image_not_supported_outlined,
                            color: const Color(MyColors.grey500), size: 22.sp),
                      ),
                    )
                  : Container(
                      color: const Color(MyColors.grey100),
                      alignment: Alignment.center,
                      child: Icon(Icons.restaurant_menu_rounded,
                          color: const Color(MyColors.grey500), size: 22.sp),
                    ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: AppText.bodyMid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    if (item.hasDiscount) ...[
                      Text(
                        money(item.price),
                        style: AppText.small.copyWith(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Text(money(item.discountPrice!),
                          style: AppText.price),
                    ] else
                      Text(money(item.price), style: AppText.price),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Obx(() {
                final saving =
                    Get.find<MenuController>().savingItemIds.contains(item.id);
                return Switch(
                  value: item.isAvailable,
                  onChanged: saving ? null : (v) => _toggle(item, v),
                );
              }),
              Text(
                item.isAvailable
                    ? 'Available'
                    : item.availableAgainAt != null
                        ? 'Back at ${DateFormat('HH:mm').format(item.availableAgainAt!)}'
                        : 'Unavailable',
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: item.isAvailable
                      ? const Color(MyColors.success)
                      : const Color(MyColors.textMute),
                ),
              ),
              if (item.isOutOfStock) ...[
                SizedBox(height: 4.h),
                const _Badge(
                  label: 'Out of stock',
                  color: Color(MyColors.error),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// On is instant. Off asks for how long: the API takes 30, 60, 120 or 240
/// minutes, or no time for "until I switch it back on".
Future<void> _toggle(MenuItemModel item, bool on) async {
  final controller = Get.find<MenuController>();
  if (on) return controller.setAvailability(item, true);
  final choice = await Get.bottomSheet<_OffFor>(
    _SoldOutSheet(item: item),
    backgroundColor: const Color(MyColors.surface),
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
  );
  if (choice == null) return;
  await controller.setAvailability(item, false, minutes: choice.minutes);
}

class _OffFor {
  final int? minutes;
  const _OffFor(this.minutes);
}

class _SoldOutSheet extends StatelessWidget {
  final MenuItemModel item;
  const _SoldOutSheet({required this.item});

  static const _options = [
    (30, '30 minutes'),
    (60, '1 hour'),
    (120, '2 hours'),
    (240, '4 hours'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(8.w, 16.h, 8.w, 8.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Text('Turn off ${item.name} for…', style: AppText.h3),
            ),
            SizedBox(height: 8.h),
            for (final (minutes, label) in _options)
              ListTile(
                leading: const Icon(Icons.timer_outlined,
                    color: Color(MyColors.primaryInk)),
                title: Text(label, style: AppText.body),
                onTap: () => Get.back(result: _OffFor(minutes)),
              ),
            ListTile(
              leading: const Icon(Icons.block_rounded,
                  color: Color(MyColors.error)),
              title: Text('Until I turn it back on', style: AppText.body),
              onTap: () => Get.back(result: const _OffFor(null)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 10.sp, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

class _MenuEmptyState extends StatelessWidget {
  const _MenuEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant_menu_rounded,
                size: 48.sp, color: const Color(MyColors.grey500)),
            SizedBox(height: 14.h),
            Text('No menu items yet', style: AppText.bodyMid),
          ],
        ),
      ),
    );
  }
}

class _MenuErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _MenuErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88.w,
              height: 88.w,
              decoration: BoxDecoration(
                color: const Color(MyColors.primary).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(Icons.cloud_off_rounded,
                  size: 38.sp, color: const Color(MyColors.primary)),
            ),
            SizedBox(height: 18.h),
            Text('Something went wrong', style: AppText.h3),
            SizedBox(height: 6.h),
            Text(message, style: AppText.small, textAlign: TextAlign.center),
            SizedBox(height: 22.h),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                child: const Text('Retry'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuSkeleton extends StatelessWidget {
  const _MenuSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(MyColors.grey100),
      highlightColor: Colors.white,
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        itemCount: 6,
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        itemBuilder: (_, __) => Container(
          height: 88.h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
      ),
    );
  }
}
