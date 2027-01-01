import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/NotificationsController.dart';
import '../models/notification_model.dart';
import '../services/push_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final controller = Get.find<NotificationsController>();

  /// Unread when the inbox was opened; they stay highlighted this visit
  /// even though opening marks them read on the server.
  final Set<String> _newIds = {};

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    await controller.fetch(silent: controller.items.isNotEmpty);
    if (!mounted) return;
    setState(() => _newIds.addAll(
        controller.items.where((n) => n.readAt == null).map((n) => n.id)));
    await controller.markAllRead();
  }

  bool _isNew(NotificationModel n) => _newIds.contains(n.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: AppBar(
        backgroundColor: const Color(MyColors.scaffold),
        elevation: 0,
        title: Text('Notifications', style: AppText.h3),
        iconTheme: const IconThemeData(color: Color(MyColors.base)),
      ),
      body: Obx(() {
        final items = controller.items;
        if (controller.isLoading.value && items.isEmpty) {
          return const Center(
              child: CircularProgressIndicator(color: Color(MyColors.primary)));
        }
        return RefreshIndicator(
          color: const Color(MyColors.primary),
          onRefresh: controller.fetch,
          child: items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(height: 160.h),
                    Icon(Icons.notifications_none_rounded,
                        size: 48.sp, color: const Color(MyColors.grey500)),
                    SizedBox(height: 14.h),
                    Text(
                      controller.error.value.isNotEmpty
                          ? controller.error.value
                          : 'No notifications yet',
                      style: AppText.bodyMid,
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 300) controller.loadMore();
                    return false;
                  },
                  child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => SizedBox(height: 10.h),
                  itemBuilder: (_, i) =>
                      _NotificationTile(item: items[i], isNew: _isNew(items[i])),
                )),
        );
      }),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel item;
  final bool isNew;
  const _NotificationTile({required this.item, required this.isNew});

  (IconData, Color) get _meta => switch (item.type) {
        _ when item.isOrderEnded => (
            Icons.block_rounded,
            const Color(MyColors.cancelled)
          ),
        'OutletUpdated' => (
            Icons.storefront_rounded,
            const Color(MyColors.accepted)
          ),
        _ => (Icons.notifications_outlined, const Color(MyColors.primary)),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _meta;
    final canOpen = item.outletId != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: canOpen ? () => PushService.instance.openOrder(item.data) : null,
        child: Container(
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: const Color(MyColors.surface),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
                color: isNew
                    ? const Color(MyColors.primary).withValues(alpha: 0.5)
                    : const Color(MyColors.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title.isNotEmpty ? item.title : titleCase(item.type),
                      style: AppText.bodyMid,
                    ),
                    if (item.body.isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(item.body, style: AppText.small),
                    ],
                    if (item.createdAt != null) ...[
                      SizedBox(height: 6.h),
                      Text(timeAgo(item.createdAt!), style: AppText.caption),
                    ],
                  ],
                ),
              ),
              if (isNew)
                Container(
                  width: 8,
                  height: 8,
                  margin: EdgeInsets.only(top: 6.h),
                  decoration: const BoxDecoration(
                      color: Color(MyColors.primary), shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
