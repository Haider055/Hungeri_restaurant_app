import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart' hide MenuController;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import '../controllers/MenuController.dart';
import '../models/menu_item_model.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/app_text_styles.dart';
import '../widgets/common.dart';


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
        actions: [
          Obx(() => TextButton(
                onPressed: () =>
                    controller.setSelecting(!controller.isSelecting.value),
                child: Text(controller.isSelecting.value ? 'Cancel' : 'Select'),
              )),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(64.h),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
            child: TextField(
              onChanged: (t) => controller.query.value = t,
              decoration: const InputDecoration(
                hintText: 'Find a dish',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Obx(() => controller.isSelecting.value
          ? _BulkBar(
              count: controller.selectedIds.length,
              busy: controller.isBulkSaving.value)
          : const SizedBox.shrink()),
      body: Obx(() {
        final isLoading = controller.isLoading.value;
        final error = controller.error.value;
        final categories =
            controller.visible;

        if (isLoading && categories.isEmpty) {
          return const _MenuSkeleton();
        }

        if (error.isNotEmpty && categories.isEmpty) {
          return _MenuErrorState(message: error, onRetry: controller.fetchMenu);
        }

        if (categories.isEmpty) {
          if (controller.query.value.trim().isNotEmpty) {
            return const CentredMessage(
                icon: Icons.search_off_rounded, label: 'No dish matches.');
          }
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
      child: Obx(() {
        final controller = Get.find<MenuController>();
        final selecting = controller.isSelecting.value;
        final picked = controller.selectedIds.contains(item.id);
        return GestureDetector(
          onTap: selecting ? () => controller.toggleSelected(item.id) : null,
          child: Row(
            children: [
              if (selecting)
                Checkbox(
                    value: picked,
                    onChanged: (_) => controller.toggleSelected(item.id)),
              Expanded(
                  child: IgnorePointer(ignoring: selecting, child: _card())),
            ],
          ),
        );
      }),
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
      child: Column(
        children: [
          _dish(),
          if (item.variants.isNotEmpty) ...[
            SizedBox(height: 6.h),
            for (final size in item.variants) _SizeRow(item: item, size: size),
          ],
        ],
      ),
    );
  }

  Widget _dish() {
    return Row(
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
                Wrap(
                  spacing: 6.w,
                  children: [
                    if (item.hasDiscount) ...[
                      Text(
                        money(item.price),
                        style: AppText.small.copyWith(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      Text(money(item.discountPrice!),
                          style: AppText.price),
                    ] else
                      Text(
                          '${item.priceIsFrom ? 'From ' : ''}${money(item.price)}',
                          style: AppText.price),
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
                item.availabilityLabel,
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
      );
  }
}

/// One size, with its own sold-out switch.
class _SizeRow extends StatelessWidget {
  final MenuItemModel item;
  final MenuVariantModel size;
  const _SizeRow({required this.item, required this.size});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(size.name, style: AppText.small)),
        Text(money(size.price), style: AppText.small),
        SizedBox(width: 8.w),
        Obx(() => Switch(
              value: size.isAvailable,
              onChanged: Get.find<MenuController>()
                      .savingItemIds
                      .contains(item.id)
                  ? null
                  : (v) => _toggleSize(item, size, v),
            )),
      ],
    );
  }
}

/// Shown while picking several dishes.
class _BulkBar extends StatelessWidget {
  final int count;
  final bool busy;
  const _BulkBar({required this.count, required this.busy});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MenuController>();
    final enabled = count > 0 && !busy;
    return Material(
      color: const Color(MyColors.surface),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
          child: Row(
            children: [
              Expanded(
                  child: Text('$count picked', style: AppText.bodyMid)),
              TextButton(
                onPressed: enabled
                    ? () => controller.setSelectedAvailability(true)
                    : null,
                child: const Text('Turn on'),
              ),
              TextButton(
                onPressed: enabled
                    ? () async {
                        final choice = await _askOffFor(
                            '$count ${count == 1 ? 'dish' : 'dishes'}');
                        if (choice != null) {
                          await controller.setSelectedAvailability(false,
                              minutes: choice.minutes);
                        }
                      }
                    : null,
                style: TextButton.styleFrom(
                    foregroundColor: const Color(MyColors.error)),
                child: const Text('Turn off'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<({int? minutes})?> _askOffFor(String what) => askHowLong(
      title: 'Turn off $what for…',
      options: const [
        (30, '30 minutes'),
        (60, '1 hour'),
        (120, '2 hours'),
        (240, '4 hours'),
      ],
      openEnded: 'Until I turn it back on',
    );

Future<void> _toggleSize(
    MenuItemModel item, MenuVariantModel size, bool on) async {
  final controller = Get.find<MenuController>();
  if (on) return controller.setVariantAvailability(item, size, true);
  final choice = await _askOffFor('${item.name} (${size.name})');
  if (choice == null) return;
  await controller.setVariantAvailability(item, size, false,
      minutes: choice.minutes);
}

/// On is instant. Off asks for how long: the API takes 30, 60, 120 or 240
/// minutes, or no time for "until I switch it back on".
Future<void> _toggle(MenuItemModel item, bool on) async {
  final controller = Get.find<MenuController>();
  if (on) return controller.setAvailability(item, true);
  final choice = await _askOffFor(item.name);
  if (choice == null) return;
  await controller.setAvailability(item, false, minutes: choice.minutes);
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
