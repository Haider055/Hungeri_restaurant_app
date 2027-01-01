import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/order_history_controller.dart';
import '../models/order_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/order_widgets.dart';

class OrderHistoryScreen extends GetView<OrderHistoryController> {
  const OrderHistoryScreen({super.key});

  static const _statuses = <(String?, String)>[
    (null, 'All'),
    ('delivered', 'Delivered'),
    ('cancelled', 'Cancelled'),
    ('rejected', 'Rejected'),
    ('pending', 'New'),
    ('preparing', 'Preparing'),
    ('ready', 'Ready'),
    ('picked_up', 'On the way'),
  ];

  static const _types = <(String?, String)>[
    (null, 'Delivery and pickup'),
    ('delivery', 'Delivery'),
    ('pickup', 'Pickup'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Order history'),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 0),
            child: TextField(
              onChanged: controller.search,
              textInputAction: TextInputAction.search,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'Order code, name or phone',
                prefixIcon: Icon(Icons.search_rounded),
                counterText: '',
                isDense: true,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 0, 0),
            child: Obx(() => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ChoiceBar(
                        options: _statuses,
                        selected: controller.status.value,
                        onSelected: controller.setStatus),
                    ChoiceBar(
                        options: _types,
                        selected: controller.type.value,
                        onSelected: controller.setType),
                    _DatesButton(controller: controller),
                  ],
                )),
          ),
          Expanded(
            child: PagedView<OrderModel>(
              controller: controller,
              emptyIcon: Icons.receipt_long_rounded,
              emptyLabel: 'No orders match.',
              itemBuilder: (o) =>
                  _HistoryCard(order: o, outletId: controller.outletId),
            ),
          ),
        ],
      ),
    );
  }
}

class _DatesButton extends StatelessWidget {
  final OrderHistoryController controller;
  const _DatesButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    final from = controller.from.value, to = controller.to.value;
    final fmt = DateFormat('d MMM');
    return Row(
      children: [
        TextButton.icon(
          icon: const Icon(Icons.date_range_rounded, size: 18),
          label: Text(from == null || to == null
              ? 'Any date'
              : '${fmt.format(from)} to ${fmt.format(to)}'),
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2024),
              lastDate: now,
              initialDateRange: from == null || to == null
                  ? null
                  : DateTimeRange(start: from, end: to),
            );
            if (picked != null) controller.setDates(picked.start, picked.end);
          },
        ),
        if (from != null)
          TextButton(
              onPressed: () => controller.setDates(null, null),
              child: const Text('Clear')),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final OrderModel order;
  final String outletId;
  const _HistoryCard({required this.order, required this.outletId});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      onTap: () => Get.toNamed(AppRoutes.orderDetail,
          arguments: OrderRef(outletId: outletId, orderId: order.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child:
                      Text('#${order.displayCode}', style: AppText.bodyMid)),
              StatusChip(
                status: order.status,
                label: order.statusLabel,
                isDelivery: order.isDelivery,
                deliveryFailed: order.deliveryFailed,
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
              '${order.customerName ?? 'Customer'} · '
              '${scheduleLabel(order.placedAt)}',
              style: AppText.small),
          SizedBox(height: 6.h),
          ValueRow(
              '${order.isDelivery ? 'Delivery' : titleCase(order.type)}, '
              '${order.totalItems} item${order.totalItems == 1 ? '' : 's'}',
              money(order.total, order.currency),
              bold: true),
        ],
      ),
    );
  }
}
