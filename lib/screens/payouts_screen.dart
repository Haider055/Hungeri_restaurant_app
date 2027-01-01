import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/payouts_controller.dart';
import '../models/payout_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

Color _statusColor(String status) => Color(switch (status) {
      'paid' => MyColors.success,
      'on_hold' => MyColors.error,
      'carried_forward' => MyColors.accepted,
      _ => MyColors.warning,
    });

class PayoutsScreen extends GetView<PayoutsController> {
  const PayoutsScreen({super.key});

  static const _filters = <(String?, String)>[
    (null, 'All'),
    ('pending', 'Awaiting payment'),
    ('processing', 'Processing'),
    ('paid', 'Paid'),
    ('on_hold', 'On hold'),
    ('carried_forward', 'Added to next payout'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Payouts'),
      body: PagedView<PayoutModel>(
        controller: controller,
        emptyIcon: Icons.payments_outlined,
        emptyLabel: 'No statements here yet.',
        header: () {
          final week = controller.running.value;
          return [
            if (week != null) _RunningWeekCard(week),
            if (week != null)
              ChoiceBar(
                  options: _filters,
                  selected: controller.status.value,
                  onSelected: controller.setStatus),
          ];
        },
        itemBuilder: (p) => SectionCard(
          onTap: () => Get.to(() => const PayoutDetailScreen(),
              binding: BindingsBuilder.put(
                  () => PayoutDetailController(controller.outletId, p.id))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueRow(p.period, signedMoney(p.figures.net),
                  bold: true,
                  valueColor: p.figures.net < 0
                      ? const Color(MyColors.error)
                      : null),
              Row(
                children: [
                  Expanded(
                      child: Text(
                          '${p.figures.orders} order${p.figures.orders == 1 ? '' : 's'}',
                          style: AppText.small)),
                  Tag(p.statusLabel, _statusColor(p.status)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunningWeekCard extends StatelessWidget {
  final RunningWeek week;
  const _RunningWeekCard(this.week);

  @override
  Widget build(BuildContext context) {
    final f = week.figures;
    final day = DateFormat('d MMM');
    return SectionCard(
      title: 'This week so far',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (week.startsOn != null && week.endsOn != null)
            Text(
                '${day.format(week.startsOn!)} to ${day.format(week.endsOn!)}, '
                '${f.orders} order${f.orders == 1 ? '' : 's'}',
                style: AppText.small),
          SizedBox(height: 8.h),
          FiguresTable(f,
              netLabel: f.net < 0 ? 'You owe Hungeri' : 'Expected payout'),
        ],
      ),
    );
  }
}

/// How the payout adds up, with a plain word on a balance below zero.
class FiguresTable extends StatelessWidget {
  final PayoutFigures f;
  final String netLabel;
  final String? adjustmentReason;

  /// The balance already moved on to the next statement.
  final bool carried;
  const FiguresTable(this.f,
      {super.key,
      required this.netLabel,
      this.adjustmentReason,
      this.carried = false});

  @override
  Widget build(BuildContext context) {
    Widget line(String label, double v, {bool minus = false, bool keep = false}) =>
        v == 0 && !keep
            ? const SizedBox.shrink()
            : ValueRow(label, signedMoney(minus ? -v : v));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        line('Gross sales', f.gross, keep: true),
        line('Commission', f.commission, minus: true, keep: true),
        line('Delivery and platform fees', f.fees, minus: true),
        line('Sales tax held by Hungeri', f.taxHeld, minus: true),
        line('Cash you already took', f.cashCollected, minus: true),
        line(
            adjustmentReason?.isNotEmpty == true
                ? 'Adjustment: $adjustmentReason'
                : 'Adjustment',
            f.adjustments),
        line('From earlier statements', f.broughtForward),
        const Divider(height: 20),
        // The label already says which way the money goes.
        ValueRow(netLabel, money(f.net.abs()),
            bold: true,
            valueColor: f.net < 0 ? const Color(MyColors.error) : null),
        if (carried) ...[
          SizedBox(height: 8.h),
          const Hint('This amount was moved into your next statement.'),
        ],
        if (f.taxToDeposit > 0) ...[
          SizedBox(height: 8.h),
          Hint('Includes ${money(f.taxToDeposit)} of sales tax that you '
              'deposit yourself.'),
        ],
      ],
    );
  }
}

class PayoutDetailScreen extends GetView<PayoutDetailController> {
  const PayoutDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final day = DateFormat('d MMM yyyy');
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Statement'),
      body: LoadView<PayoutModel>(
        controller: controller,
        builder: (p) => [
          SectionCard(
            title: p.period,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tag(p.statusLabel, _statusColor(p.status)),
                SizedBox(height: 10.h),
                if (p.paidAt != null)
                  ValueRow('Paid on', day.format(p.paidAt!)),
                if (p.reference?.isNotEmpty == true)
                  ValueRow('Reference', p.reference!),
                ValueRow('Orders', '${p.figures.orders}'),
                const Divider(height: 20),
                FiguresTable(p.figures,
                    netLabel: p.figures.net < 0
                        ? 'You owe Hungeri'
                        : 'Net payable',
                    adjustmentReason: p.adjustmentReason,
                    carried: p.isCarried),
              ],
            ),
          ),
          if (p.orderList.isNotEmpty) ...[
            SizedBox(height: 12.h),
            SectionCard(
              title: 'Orders',
              child: Column(
                children: [
                  for (final o in p.orderList)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: Column(
                        children: [
                          ValueRow('#${o.code}', money(o.youEarn), bold: true),
                          ValueRow(
                              [
                                if (o.deliveredAt != null)
                                  scheduleLabel(o.deliveredAt!),
                                titleCase(o.paymentMethod),
                              ].join(' · '),
                              'of ${money(o.total)}'),
                        ],
                      ),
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
