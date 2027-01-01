import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/OrdersController.dart';
import '../controllers/outlet_status_controller.dart';
import '../models/order_model.dart';
import '../services/realtime_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/order_widgets.dart';
import '../widgets/taking_orders_bar.dart';

enum _OrdersKind { incoming, active, past }

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(MyColors.scaffold),
        appBar: AppBar(
          backgroundColor: const Color(MyColors.scaffold),
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(controller.outletName,
                  style: AppText.h3,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Obx(() => LiveBadge(
                  connected: RealtimeService.instance.connected.value)),
            ],
          ),
          iconTheme: const IconThemeData(color: Color(MyColors.base)),
          actions: [
            IconButton(
              tooltip: 'Order history',
              icon: const Icon(Icons.manage_search_rounded),
              onPressed: () => Get.toNamed(AppRoutes.orderHistory,
                  arguments: controller.outletId),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(48.h),
            child: TabBar(
              labelColor: const Color(MyColors.primaryInk),
              unselectedLabelColor: const Color(MyColors.textMute),
              indicatorColor: const Color(MyColors.primary),
              indicatorWeight: 3,
              labelStyle:
                  TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
              unselectedLabelStyle:
                  TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500),
              tabs: [
                Obx(() => Tab(text: 'New (${controller.incoming.length})')),
                Obx(() => Tab(text: 'Active (${controller.active.length})')),
                const Tab(text: 'Past'),
              ],
            ),
          ),
        ),
        body: Column(
          children: [
            TakingOrdersBar(controller: Get.find<OutletStatusController>()),
            const Expanded(
              child: TabBarView(
                children: [
                  _OrdersList(kind: _OrdersKind.incoming),
                  _OrdersList(kind: _OrdersKind.active),
                  _OrdersList(kind: _OrdersKind.past),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  final _OrdersKind kind;
  const _OrdersList({required this.kind});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    return Obx(() {
      final List<OrderModel> list = switch (kind) {
        _OrdersKind.incoming => controller.incoming,
        _OrdersKind.active => controller.active,
        _OrdersKind.past => controller.past,
      };
      final now = controller.now.value;
      // Read so Obx rebuilds when an action starts or finishes.
      final busy = controller.busyOrderIds.toSet();

      if (controller.isLoading.value && controller.orders.isEmpty) {
        return const Center(
            child: CircularProgressIndicator(color: Color(MyColors.primary)));
      }

      final Widget content;
      if (controller.error.value.isNotEmpty && controller.orders.isEmpty) {
        content = _Message(
          icon: Icons.wifi_off_rounded,
          label: controller.error.value,
          action: TextButton(
              onPressed: controller.fetch, child: const Text('Try again')),
        );
      } else if (list.isEmpty) {
        content = _EmptyOrders(kind: kind);
      } else {
        content = ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 24.h),
          itemCount: list.length,
          separatorBuilder: (_, __) => SizedBox(height: 12.h),
          itemBuilder: (_, i) => _OrderCard(
            order: list[i],
            kind: kind,
            now: now,
            busy: busy.contains(list[i].id),
          ),
        );
      }

      return RefreshIndicator(
        color: const Color(MyColors.primary),
        onRefresh: controller.fetch,
        child: content,
      );
    });
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final _OrdersKind kind;
  final DateTime now;
  final bool busy;
  const _OrderCard({
    required this.order,
    required this.kind,
    required this.now,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    final itemsSummary = order.items.isNotEmpty
        ? order.items.map((i) => '${i.qty}x ${i.title}').join(', ')
        : order.totalItems > 0
            ? '${order.totalItems} item${order.totalItems > 1 ? 's' : ''}'
            : null;
    final step = order.nextStep;
    final isNew = kind == _OrdersKind.incoming;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: () => Get.toNamed(AppRoutes.orderDetail,
            arguments:
                OrderRef(outletId: controller.outletId, orderId: order.id)),
        child: Container(
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: const Color(MyColors.surface),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isNew
                  ? const Color(MyColors.pending).withValues(alpha: 0.5)
                  : const Color(MyColors.border),
              width: isNew ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('#${order.displayCode}',
                        style: AppText.bodyMid),
                  ),
                  Pill(
                    label: order.isDelivery ? 'Delivery' : titleCase(order.type),
                    color: const Color(MyColors.textMute),
                    icon: order.isDelivery
                        ? Icons.delivery_dining_outlined
                        : Icons.shopping_bag_outlined,
                  ),
                  SizedBox(width: 6.w),
                  StatusChip(
                    status: order.status,
                    label: order.statusLabel,
                    isDelivery: order.isDelivery,
                    deliveryFailed: order.deliveryFailed,
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              Row(
                children: [
                  Icon(Icons.person_outline_rounded,
                      size: 14.sp, color: const Color(MyColors.textMute)),
                  SizedBox(width: 4.w),
                  Expanded(
                    child: Text(
                      order.customerName ?? 'Customer',
                      style: AppText.small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(timeAgo(order.placedAt, now), style: AppText.caption),
                ],
              ),
              if (order.isScheduled && order.scheduledFor != null) ...[
                SizedBox(height: 6.h),
                Pill(
                  label: 'Scheduled for ${scheduleLabel(order.scheduledFor!)}',
                  color: const Color(MyColors.accepted),
                  icon: Icons.event_outlined,
                ),
              ],
              if ((order.promisedAt != null || order.isLate) &&
                  order.status.isActive) ...[
                SizedBox(height: 4.h),
                Text(
                  order.promisedAt != null
                      ? dueLabel(order.promisedAt!, now)
                      : 'Late',
                  style: AppText.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: order.isLateAt(now)
                        ? const Color(MyColors.error)
                        : const Color(MyColors.textMute),
                  ),
                ),
              ],
              if (itemsSummary != null) ...[
                SizedBox(height: 10.h),
                Text(
                  itemsSummary,
                  style: AppText.small,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              SizedBox(height: 10.h),
              Container(height: 1, color: const Color(MyColors.border)),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Text('Total', style: AppText.caption),
                  const Spacer(),
                  Text(money(order.total, order.currency),
                      style: AppText.price),
                ],
              ),
              if (order.status.isNew) ...[
                // Not for an order for later: its clock starts nearer the time.
                if (!order.isScheduled &&
                    order.waitingMinutesAt(now) >= 3) ...[
                  SizedBox(height: 12.h),
                  Hint(
                    'Waiting ${order.waitingMinutesAt(now)} min. Hungeri '
                    'cancels orders that nobody answers.',
                    color: const Color(MyColors.error),
                    icon: Icons.timer_outlined,
                  ),
                ],
                SizedBox(height: 12.h),
                AcceptRejectButtons(
                  busy: busy,
                  onAccept: () async {
                    final mins = await askPrepTime(order);
                    if (mins != null) {
                      await controller.accept(order, prepMinutes: mins);
                    }
                  },
                  onReject: () async {
                    final reason = await askRejectReason(order);
                    if (reason != null) await controller.reject(order, reason);
                  },
                ),
              ],
              if (step != null) ...[
                SizedBox(height: 12.h),
                StepButton(
                  step: step,
                  busy: busy,
                  onPressed: () => controller.advance(order, step),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  final _OrdersKind kind;
  const _EmptyOrders({required this.kind});

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (kind) {
      _OrdersKind.incoming => (
          Icons.inbox_rounded,
          'No new orders. They will appear here as soon as they are placed.'
        ),
      _OrdersKind.active => (Icons.soup_kitchen_outlined, 'Nothing in the kitchen'),
      _OrdersKind.past => (Icons.receipt_long_rounded, 'No past orders yet'),
    };
    return _Message(icon: icon, label: label);
  }
}

/// Scrollable so pull-to-refresh works on empty and error states too.
class _Message extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? action;
  const _Message({required this.icon, required this.label, this.action});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: constraints.maxHeight,
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 48.sp, color: const Color(MyColors.grey500)),
                  SizedBox(height: 14.h),
                  Text(label,
                      style: AppText.bodyMid, textAlign: TextAlign.center),
                  if (action != null) ...[SizedBox(height: 8.h), action!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
