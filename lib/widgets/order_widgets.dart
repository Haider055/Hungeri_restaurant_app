import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../models/order_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';


(String, Color, IconData) statusMeta(OrderStatus s) => switch (s) {
      OrderStatus.pending => (
          'New',
          const Color(MyColors.pending),
          Icons.notifications_active_outlined
        ),
      OrderStatus.accepted => (
          'Accepted',
          const Color(MyColors.accepted),
          Icons.thumb_up_alt_outlined
        ),
      OrderStatus.preparing => (
          'Preparing',
          const Color(MyColors.preparing),
          Icons.soup_kitchen_outlined
        ),
      OrderStatus.ready => (
          'Ready',
          const Color(MyColors.ready),
          Icons.check_circle_outline_rounded
        ),
      OrderStatus.pickedUp => (
          'On the way',
          const Color(MyColors.dispatched),
          Icons.delivery_dining_outlined
        ),
      OrderStatus.delivered => (
          'Delivered',
          const Color(MyColors.delivered),
          Icons.task_alt_rounded
        ),
      OrderStatus.rejected => (
          'Rejected',
          const Color(MyColors.cancelled),
          Icons.cancel_outlined
        ),
      OrderStatus.cancelled => (
          'Cancelled',
          const Color(MyColors.cancelled),
          Icons.block_rounded
        ),
      OrderStatus.unknown => (
          'Updating',
          const Color(MyColors.grey500),
          Icons.sync_rounded
        ),
    };

(IconData, Color) stepMeta(OrderStep step) => step.waiting
    ? (Icons.hourglass_top_rounded, const Color(MyColors.grey500))
    : switch (step.to) {
      OrderStatus.preparing => (
          Icons.soup_kitchen_outlined,
          const Color(MyColors.preparing)
        ),
      OrderStatus.ready => (
          Icons.check_circle_outline_rounded,
          const Color(MyColors.ready)
        ),
      OrderStatus.pickedUp => (
          Icons.delivery_dining_outlined,
          const Color(MyColors.dispatched)
        ),
      OrderStatus.delivered => (
          Icons.task_alt_rounded,
          const Color(MyColors.delivered)
        ),
      _ => (Icons.arrow_forward_rounded, const Color(MyColors.primary)),
    };

class StatusChip extends StatelessWidget {
  final OrderStatus status;
  /// The server's status_label; used only for a status the app doesn't know.
  final String? label;
  final bool isDelivery;
  final bool deliveryFailed;
  const StatusChip({
    super.key,
    required this.status,
    this.label,
    this.isDelivery = true,
    this.deliveryFailed = false,
  });

  @override
  Widget build(BuildContext context) {
    final (known, color, _) = statusMeta(status);
    return Pill(
        label: deliveryFailed
            ? 'Delivery failed'
            : status == OrderStatus.pickedUp && !isDelivery
                ? 'Collected'
                : status == OrderStatus.unknown
                    ? label ?? known
                    : known,
        color: color);
  }
}

class Pill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const Pill({super.key, required this.label, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.sp, color: color),
            SizedBox(width: 3.w),
          ],
          Text(label,
              style: TextStyle(
                  fontSize: 10.sp, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

/// Green dot when the socket is up; otherwise the screen is on slow poll.
class LiveBadge extends StatelessWidget {
  final bool connected;
  const LiveBadge({super.key, required this.connected});

  @override
  Widget build(BuildContext context) {
    final color = connected
        ? const Color(MyColors.success)
        : const Color(MyColors.grey500);
    return Tooltip(
      message: connected
          ? 'Orders update live'
          : 'Live updates paused, refreshing every 45 seconds',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: 5.w),
          Text(connected ? 'Live' : 'Offline',
              style: TextStyle(
                  fontSize: 11.sp, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

/// Accept / Reject pair for a new order.
class AcceptRejectButtons extends StatelessWidget {
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final double verticalPadding;

  const AcceptRejectButtons({
    super.key,
    required this.busy,
    required this.onAccept,
    required this.onReject,
    this.verticalPadding = 11,
  });

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r));
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: busy ? null : onReject,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(MyColors.error),
              side: const BorderSide(color: Color(MyColors.error)),
              padding: EdgeInsets.symmetric(vertical: verticalPadding.h),
              shape: shape,
            ),
            child: const Text('Reject'),
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: ElevatedButton(
            onPressed: busy ? null : onAccept,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(MyColors.primary),
              foregroundColor: const Color(MyColors.onPrimary),
              padding: EdgeInsets.symmetric(vertical: verticalPadding.h),
              shape: shape,
            ),
            child: busy
                ? const _Spinner(color: Color(MyColors.onPrimary))
                : const Text('Accept'),
          ),
        ),
      ],
    );
  }
}

/// The single "next status" button for an active order.
class StepButton extends StatelessWidget {
  final OrderStep step;
  final bool busy;
  final VoidCallback onPressed;
  final double verticalPadding;

  const StepButton({
    super.key,
    required this.step,
    required this.busy,
    required this.onPressed,
    this.verticalPadding = 11,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, color) = stepMeta(step);
    // Amber needs dark text; the darker status colours keep white.
    final fg = color.computeLuminance() > 0.5
        ? const Color(MyColors.onPrimary)
        : Colors.white;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: busy || step.waiting ? null : onPressed,
        icon: busy ? _Spinner(color: fg) : Icon(icon, size: 18.sp),
        label: Text(step.label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: fg,
          disabledBackgroundColor: color.withValues(alpha: 0.5),
          disabledForegroundColor: fg,
          padding: EdgeInsets.symmetric(vertical: verticalPadding.h),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  final Color color;
  const _Spinner({required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 16.w,
        height: 16.w,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      );
}

/// Asks how long the kitchen needs. Returns null when the user backs out.
Future<int?> askPrepTime(OrderModel order) =>
    Get.dialog<int>(_PrepTimeDialog(order: order));

class _PrepTimeDialog extends StatefulWidget {
  final OrderModel order;
  const _PrepTimeDialog({required this.order});

  @override
  State<_PrepTimeDialog> createState() => _PrepTimeDialogState();
}

class _PrepTimeDialogState extends State<_PrepTimeDialog> {
  static const _options = [10, 15, 20, 30, 45, 60];
  late int _minutes = _options.contains(widget.order.preparationMinutes)
      ? widget.order.preparationMinutes!
      : 20;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      title: Text('Accept order ${widget.order.displayCode}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How long will it take to prepare?', style: AppText.small),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final m in _options)
                ChoiceChip(
                  label: Text('$m min'),
                  selected: _minutes == m,
                  onSelected: (_) => setState(() => _minutes = m),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        TextButton(
          onPressed: () => Get.back(result: _minutes),
          child: const Text('Accept',
              style: TextStyle(
                  color: Color(MyColors.primaryInk),
                  fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

/// Asks why. Returns null when the user backs out.
Future<ReasonChoice?> askRejectReason(OrderModel order) =>
    Get.dialog<ReasonChoice>(_RejectDialog(order: order));

/// Same, for cancelling an order already accepted (allowed up to `ready`).
Future<ReasonChoice?> askCancelReason(OrderModel order) =>
    Get.dialog<ReasonChoice>(_RejectDialog(order: order, cancelling: true));

class _RejectDialog extends StatefulWidget {
  final OrderModel order;
  final bool cancelling;
  const _RejectDialog({required this.order, this.cancelling = false});

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  /// The codes a restaurant may give (CancellationReason::choosable() on the
  /// server); the text box is the free-text `note`. The rest, such as
  /// no_response, are Hungeri's alone and are refused.
  static const _reasons = [
    ('out_of_stock', 'Items out of stock'),
    ('too_busy', 'Kitchen too busy'),
    ('closing_soon', 'Closing soon'),
    ('cannot_deliver_there', 'Outside delivery area'),
    ('technical_issue', 'Technical issue'),
    ('customer_request', 'Customer asked to cancel'),
    ('other', 'Other'),
  ];
  final _other = TextEditingController();
  String? _picked;

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      title: Text('${widget.cancelling ? 'Cancel' : 'Reject'} order '
          '${widget.order.displayCode}?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('The customer will be told. Pick a reason:',
                style: AppText.small),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                for (final (code, label) in _reasons)
                  ChoiceChip(
                    label: Text(label),
                    selected: _picked == code,
                    onSelected: (v) =>
                        setState(() => _picked = v ? code : null),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _other,
              maxLength: 200,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: _picked == 'other'
                    ? 'What happened?'
                    : 'Note for the customer (optional)',
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Keep order')),
        TextButton(
          // "Other" needs the note to say what happened.
          onPressed: _picked == null ||
                  (_picked == 'other' && _other.text.trim().isEmpty)
              ? null
              : () {
                  final typed = _other.text.trim();
                  Get.back(
                      result:
                          ReasonChoice(_picked!, typed.isEmpty ? null : typed));
                },
          child: Text(widget.cancelling ? 'Cancel order' : 'Reject',
              style: const TextStyle(
                  color: Color(MyColors.error), fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
