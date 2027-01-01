import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/OrderDetailController.dart';
import '../models/order_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/order_widgets.dart';

final DateFormat _dateFmt = DateFormat('MMM d, yyyy • h:mm a');

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ref = Get.arguments as OrderRef;
    final controller = Get.find<OrderDetailController>(tag: ref.orderId);

    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: AppBar(
        backgroundColor: const Color(MyColors.scaffold),
        elevation: 0,
        title: Obx(() {
          final order = controller.order.value;
          return Text(order != null ? '#${order.displayCode}' : 'Order',
              style: AppText.h3);
        }),
        iconTheme: const IconThemeData(color: Color(MyColors.base)),
      ),
      body: Obx(() {
        final order = controller.order.value;
        if (order == null) {
          if (controller.isLoading.value) {
            return const Center(
                child:
                    CircularProgressIndicator(color: Color(MyColors.primary)));
          }
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                    controller.error.value.isNotEmpty
                        ? controller.error.value
                        : 'This order could not be found.',
                    style: AppText.bodyMid,
                    textAlign: TextAlign.center),
                TextButton(
                    onPressed: controller.load, child: const Text('Try again')),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: const Color(MyColors.primary),
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
            children: [
              _StatusBanner(order: order),
              if (order.cancellationReason != null &&
                  (order.status == OrderStatus.rejected ||
                      order.status == OrderStatus.cancelled)) ...[
                SizedBox(height: 10.h),
                _InfoRow(
                  icon: Icons.info_outline_rounded,
                  label: [
                    [
                      if (order.cancelledByLabel != null)
                        'By ${order.cancelledByLabel}',
                      order.cancellationReason!,
                    ].join(': '),
                    if (order.cancellationNote != null) order.cancellationNote!,
                  ].join('\n'),
                ),
              ],
              if (order.isScheduled && order.scheduledFor != null) ...[
                SizedBox(height: 10.h),
                _InfoRow(
                  icon: Icons.event_outlined,
                  label:
                      'Scheduled for ${_dateFmt.format(order.scheduledFor!)}',
                ),
              ],
              if (controller.error.value.isNotEmpty) ...[
                SizedBox(height: 10.h),
                Text('Could not refresh: ${controller.error.value}',
                    style: AppText.caption
                        .copyWith(color: const Color(MyColors.error))),
              ],
              SizedBox(height: 16.h),
              _SectionCard(
                title: 'Customer',
                child: Column(
                  children: [
                    _InfoRow(
                        icon: Icons.person_outline_rounded,
                        label: order.customerName ?? 'Customer'),
                    if (order.customerPhone != null)
                      _InfoRow(
                        icon: Icons.call_outlined,
                        label: order.customerPhone!,
                        onTap: () => _copy(order.customerPhone!),
                      ),
                    if (order.isDelivery && order.address != null)
                      _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: order.address!),
                    if (!order.isDelivery)
                      _InfoRow(
                          icon: Icons.shopping_bag_outlined,
                          label: '${titleCase(order.type)}: customer collects'),
                    if (order.paymentMethod != null)
                      _InfoRow(
                        icon: Icons.payments_outlined,
                        label: order.isCashToCollect
                            ? order.isDelivery
                                ? 'Cash: the rider collects ${money(order.total, order.currency)}'
                                : 'Cash: collect ${money(order.total, order.currency)}'
                            : [
                                titleCase(order.paymentMethod!),
                                if (order.paymentStatus != null)
                                  titleCase(order.paymentStatus!),
                              ].join(' · '),
                      ),
                  ],
                ),
              ),
              if (order.notes != null) ...[
                SizedBox(height: 16.h),
                _SectionCard(
                  title: 'Customer note',
                  child: Text(order.notes!, style: AppText.body),
                ),
              ],
              if (order.riderName != null) ...[
                SizedBox(height: 16.h),
                _SectionCard(
                  title: 'Rider',
                  child: Column(
                    children: [
                      _InfoRow(
                          icon: Icons.delivery_dining_outlined,
                          label: order.riderName!),
                      if (order.riderPhone != null)
                        _InfoRow(
                          icon: Icons.call_outlined,
                          label: order.riderPhone!,
                          onTap: () => _copy(order.riderPhone!),
                        ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 16.h),
              _ItemsCard(order: order),
              SizedBox(height: 16.h),
              _BillBreakdownCard(order: order),
              SizedBox(height: 16.h),
              _SectionCard(
                title: 'Order info',
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.access_time_rounded,
                      label: 'Placed ${_dateFmt.format(order.placedAt)}',
                    ),
                    if (order.preparationMinutes != null)
                      _InfoRow(
                        icon: Icons.soup_kitchen_outlined,
                        label: 'Prep time ${order.preparationMinutes} min',
                      ),
                    if (order.promisedAt != null)
                      _InfoRow(
                        icon: Icons.timer_outlined,
                        label: 'Promised by ${_dateFmt.format(order.promisedAt!)}',
                      ),
                    for (final (label, at) in [
                      ('Accepted', order.acceptedAt),
                      ('Ready', order.readyAt),
                      ('Picked up', order.pickedUpAt),
                      ('Delivered', order.deliveredAt),
                      (
                        order.status == OrderStatus.rejected
                            ? 'Rejected'
                            : 'Cancelled',
                        order.cancelledAt
                      ),
                    ])
                      if (at != null)
                        _InfoRow(
                          icon: Icons.check_rounded,
                          label: '$label ${_dateFmt.format(at)}',
                        ),
                  ],
                ),
              ),
              if (order.events.isNotEmpty) ...[
                SizedBox(height: 16.h),
                _SectionCard(
                  title: 'History',
                  child: Column(
                    children: [
                      for (final e in order.events)
                        _InfoRow(
                          icon: Icons.history_rounded,
                          label: [
                            e.description,
                            if (e.note != null) e.note!,
                            if (e.at != null) _dateFmt.format(e.at!),
                          ].join('\n'),
                        ),
                    ],
                  ),
                ),
              ],
              if (order.reviewRating != null) ...[
                SizedBox(height: 16.h),
                _SectionCard(
                  title: 'Customer review',
                  child: _InfoRow(
                    icon: Icons.star_rounded,
                    label: [
                      '${order.reviewRating} out of 5',
                      if (order.reviewComment != null) order.reviewComment!,
                    ].join('\n'),
                  ),
                ),
              ],
            ],
          ),
        );
      }),
      bottomNavigationBar: Obx(() {
        final order = controller.order.value;
        if (order == null) return const SizedBox.shrink();
        final busy = controller.isBusy;
        final step = order.nextStep;
        final Widget child;
        if (order.status.isNew) {
          child = AcceptRejectButtons(
            busy: busy,
            verticalPadding: 13,
            onAccept: () async {
              final mins = await askPrepTime(order);
              if (mins != null) await controller.accept(prepMinutes: mins);
            },
            onReject: () async {
              final reason = await askRejectReason(order);
              if (reason != null) await controller.reject(reason);
            },
          );
        } else if (step != null || order.canCancel) {
          // A delivery at `ready` has no kitchen step (the rider moves it
          // on) but can still be cancelled.
          child = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (step != null)
                StepButton(
                  step: step,
                  busy: busy,
                  verticalPadding: 13,
                  onPressed: () => controller.advance(step),
                ),
              if (order.canCancel)
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final reason = await askCancelReason(order);
                          if (reason != null) await controller.cancel(reason);
                        },
                  style: TextButton.styleFrom(
                      foregroundColor: const Color(MyColors.error)),
                  child: const Text('Cancel order'),
                ),
            ],
          );
        } else {
          return const SizedBox.shrink();
        }
        return Container(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
          decoration: BoxDecoration(
            color: const Color(MyColors.surface),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(top: false, child: child),
        );
      }),
    );
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    Get.snackbar('Copied', text, snackPosition: SnackPosition.BOTTOM);
  }
}

class _StatusBanner extends StatelessWidget {
  final OrderModel order;
  const _StatusBanner({required this.order});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = statusMeta(order.status);
    final text = switch (order.status) {
      OrderStatus.pending => 'Awaiting your response',
      OrderStatus.accepted => order.isWaitingForRider
          ? 'Accepted, waiting for a rider to take it'
          : 'Accepted, start preparing',
      OrderStatus.preparing => 'Being prepared',
      OrderStatus.ready =>
        order.isDelivery ? 'Ready, waiting for the rider' : 'Ready for collection',
      OrderStatus.pickedUp => order.isDelivery
          ? 'On the way to the customer'
          : 'Collected by the customer',
      OrderStatus.cancelled when order.deliveryFailed => 'Delivery failed',
      OrderStatus.unknown => order.statusLabel ?? label,
      _ => label,
    };
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: 14.sp, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: const Color(MyColors.surface),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(MyColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.h3),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _InfoRow({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 5.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16.sp, color: const Color(MyColors.textMute)),
            SizedBox(width: 10.w),
            Expanded(child: Text(label, style: AppText.body)),
            if (onTap != null)
              Icon(Icons.copy_rounded,
                  size: 14.sp, color: const Color(MyColors.textMute)),
          ],
        ),
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  final OrderModel order;
  const _ItemsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    if (order.items.isEmpty) {
      return _SectionCard(
        title: 'Items',
        child: Text('Item details are not available.', style: AppText.small),
      );
    }
    return _SectionCard(
      title: 'Items (${order.totalItems})',
      child: Column(
        children: [
          for (final item in order.items) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: const Color(MyColors.primary).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text('${item.qty}x',
                      style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(MyColors.primaryInk))),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: AppText.body),
                      if (item.options.isNotEmpty)
                        Text(item.options.join(', '), style: AppText.caption),
                      if (item.notes != null)
                        Text('Note: ${item.notes}',
                            style: AppText.caption.copyWith(
                                color: const Color(MyColors.warning),
                                fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Text(money(item.total, order.currency),
                    style: AppText.bodyMid),
              ],
            ),
            if (item != order.items.last) SizedBox(height: 10.h),
          ],
        ],
      ),
    );
  }
}

class _BillBreakdownCard extends StatelessWidget {
  final OrderModel order;
  const _BillBreakdownCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final c = order.currency;
    return _SectionCard(
      title: 'Bill',
      child: Column(
        children: [
          if (order.subtotal != null)
            _AmountRow(label: 'Subtotal', value: order.subtotal!, currency: c),
          if ((order.discount ?? 0) > 0)
            _AmountRow(
                label: 'Discount',
                value: -order.discount!,
                currency: c,
                valueColor: const Color(MyColors.success)),
          if ((order.deliveryFee ?? 0) > 0)
            _AmountRow(
                label: 'Delivery fee', value: order.deliveryFee!, currency: c),
          if ((order.packagingFee ?? 0) > 0)
            _AmountRow(
                label: 'Packaging', value: order.packagingFee!, currency: c),
          if ((order.platformFee ?? 0) > 0)
            _AmountRow(
                label: 'Platform fee', value: order.platformFee!, currency: c),
          if ((order.tax ?? 0) > 0)
            _AmountRow(
                label: order.taxPercent != null
                    ? 'Sales tax (${percent(order.taxPercent!)})'
                    : 'Tax',
                value: order.tax!,
                currency: c),
          SizedBox(height: 6.h),
          Container(height: 1, color: const Color(MyColors.border)),
          SizedBox(height: 10.h),
          _AmountRow(
            label: 'Total paid by customer',
            value: order.total,
            currency: c,
            bold: true,
          ),
          if (order.commission != null || order.youEarn != null) ...[
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: const Color(MyColors.scaffold),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                children: [
                  if (order.commission != null)
                    _AmountRow(
                      // The rate is 0 on banded commission, where only the
                      // amount means anything.
                      label: (order.commissionRate ?? 0) > 0
                          ? 'Hungeri commission (${percent(order.commissionRate!)})'
                          : 'Hungeri commission',
                      value: -order.commission!,
                      currency: c,
                      valueColor: const Color(MyColors.error),
                    ),
                  if (order.youEarn != null)
                    _AmountRow(
                      label: 'Your earning',
                      value: order.youEarn!,
                      currency: c,
                      bold: true,
                      valueColor: const Color(MyColors.success),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final double value;
  final String currency;
  final bool bold;
  final Color? valueColor;
  const _AmountRow({
    required this.label,
    required this.value,
    required this.currency,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final formatted =
        '${value < 0 ? '- ' : ''}${money(value.abs(), currency)}';
    final style = bold
        ? AppText.bodyMid
            .copyWith(fontWeight: FontWeight.w700, color: valueColor)
        : AppText.small
            .copyWith(color: valueColor ?? const Color(MyColors.base));

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          Text(label, style: bold ? AppText.bodyMid : AppText.small),
          const Spacer(),
          Text(formatted, style: style),
        ],
      ),
    );
  }
}
