import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/outlet_status_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import 'common.dart';

/// Whether customers can order now, and the switch that pauses new orders.
class TakingOrdersBar extends StatelessWidget {
  final OutletStatusController controller;
  const TakingOrdersBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = controller.data.value;
      final saving = controller.isSaving.value;
      if (s == null) return const SizedBox.shrink();
      final color =
          s.isOpenNow ? const Color(MyColors.success) : const Color(MyColors.warning);
      final detail = s.isOpenNow
          ? 'Customers can order now'
          : [
              s.closedReason ?? 'Closed',
              if (s.nextOpeningAt != null)
                'Opens ${scheduleLabel(s.nextOpeningAt!)}.',
            ].join(' ');
      return Container(
        margin: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 0),
        padding: EdgeInsets.fromLTRB(14.w, 6.h, 8.w, 6.h),
        decoration: BoxDecoration(
          color: const Color(MyColors.surface),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      s.isAcceptingOrders
                          ? 'Taking orders'
                          : 'New orders paused',
                      style: AppText.bodyMid),
                  Text(detail, style: AppText.caption),
                ],
              ),
            ),
            Switch(
              value: s.isAcceptingOrders,
              onChanged: saving || !s.canSwitch ? null : _switch,
            ),
          ],
        ),
      );
    });
  }

  Future<void> _switch(bool on) async {
    if (on) return controller.setOpen(true);
    final choice = await askHowLong(
      title: 'Pause new orders for…',
      options: const [
        (15, '15 minutes'),
        (30, '30 minutes'),
        (60, '1 hour'),
        (120, '2 hours'),
      ],
      openEnded: 'Until I switch it back on',
    );
    if (choice != null) {
      await controller.setOpen(false, minutes: choice.minutes);
    }
  }
}
