import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/reports_controller.dart';
import '../models/report_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class ReportsScreen extends GetView<ReportsController> {
  const ReportsScreen({super.key});

  static const _periods = <(int?, String)>[
    (7, '7 days'),
    (14, '14 days'),
    (30, '30 days'),
    (90, '90 days'),
  ];

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
        context: context, firstDate: DateTime(2024), lastDate: now);
    if (picked == null) return;
    if (picked.duration.inDays >= 366) {
      Get.snackbar('Pick a shorter period', 'A report covers up to one year.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    controller.setRange(picked.start, picked.end);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Reports', actions: [
        IconButton(
          tooltip: 'Pick dates',
          icon: const Icon(Icons.date_range_rounded),
          onPressed: () => _pickRange(context),
        ),
      ]),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 0, 0),
            child: Obx(() => Align(
                  alignment: Alignment.centerLeft,
                  child: ChoiceBar(
                      options: _periods,
                      selected: controller.days.value,
                      onSelected: controller.setDays),
                )),
          ),
          Expanded(
            child: LoadView<ReportModel>(
                controller: controller, builder: _sections),
          ),
        ],
      ),
    );
  }

  List<Widget> _sections(ReportModel r) {
    final day = DateFormat('d MMM');
    final gap = SizedBox(height: 12.h);
    return [
      if (r.from != null && r.to != null)
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Text('${day.format(r.from!)} to ${day.format(r.to!)}',
              style: AppText.small),
        ),
      SectionCard(
        child: Column(
          children: [
            ValueRow('Gross sales', money(r.gross, r.currency), bold: true),
            ValueRow('Commission', signedMoney(-r.commission, r.currency)),
            ValueRow('You earn', money(r.youEarn, r.currency), bold: true),
            const Divider(height: 20),
            ValueRow('Orders', '${r.orders}'),
            ValueRow('Delivered', '${r.delivered}'),
            ValueRow('Average order', money(r.averageBasket, r.currency)),
            if (r.averagePrepMinutes > 0)
              ValueRow('Average cooking time',
                  '${r.averagePrepMinutes.round()} min'),
            ValueRow(
                'Orders accepted',
                r.acceptanceRate == null
                    ? 'No orders yet'
                    : percent(r.acceptanceRate!)),
          ],
        ),
      ),
      if (r.trend.isNotEmpty) ...[
        gap,
        SectionCard(
          title: 'Gross sales by day',
          child: SalesByDay(
              days: r.trend, currency: r.currency, picked: controller.pickedDay),
        ),
      ],
      if (r.topItems.isNotEmpty) ...[
        gap,
        SectionCard(
          title: 'Top dishes',
          child: Column(
            children: [
              for (final i in r.topItems)
                ValueRow(
                    '${i.units} × ${i.name}', money(i.revenue, r.currency)),
            ],
          ),
        ),
      ],
      if (r.lost.isNotEmpty) ...[
        gap,
        SectionCard(
          title: 'Orders lost',
          child: Column(
            children: [
              for (final l in r.lost) ValueRow(l.label, '${l.count}'),
            ],
          ),
        ),
      ],
    ];
  }
}

/// One bar a day. Tapping or dragging names the day above the bars.
class SalesByDay extends StatelessWidget {
  final List<ReportDay> days;
  final String currency;
  final RxnInt picked;
  const SalesByDay(
      {super.key,
      required this.days,
      required this.currency,
      required this.picked});

  @override
  Widget build(BuildContext context) {
    final most = days.fold<double>(0, (m, d) => d.gross > m ? d.gross : m);
    final label = DateFormat('EEE d MMM');
    final short = DateFormat('d MMM');
    return Obx(() {
      final i = picked.value;
      final d = i != null && i < days.length ? days[i] : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            d == null
                ? most == 0
                    ? 'No sales in this period.'
                    : 'Best day: ${money(most, currency)}. Tap a bar for its day.'
                : '${label.format(d.date)}: ${money(d.gross, currency)}, '
                    '${d.orders} order${d.orders == 1 ? '' : 's'}',
            style: d == null ? AppText.caption : AppText.small.copyWith(
                color: const Color(MyColors.base),
                fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 10.h),
          LayoutBuilder(builder: (context, box) {
            final width = box.maxWidth / days.length;
            void pick(Offset at) => picked.value =
                (at.dx / width).floor().clamp(0, days.length - 1).toInt();
            return Semantics(
              label: 'Gross sales for each of ${days.length} days',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (t) => pick(t.localPosition),
                onHorizontalDragUpdate: (t) => pick(t.localPosition),
                child: SizedBox(
                  height: 130.h,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (n, day) in days.indexed)
                        SizedBox(
                          width: width,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: (width - 2).clamp(1, 24),
                              height: most == 0
                                  ? 1
                                  : (day.gross / most * 128.h)
                                      .clamp(1, 128.h)
                                      .toDouble(),
                              decoration: BoxDecoration(
                                color: Color(n == i
                                    ? MyColors.primaryInk
                                    : MyColors.primaryDeep),
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Divider(height: 1),
          SizedBox(height: 6.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(short.format(days.first.date), style: AppText.caption),
              if (days.length > 1)
                Text(short.format(days.last.date), style: AppText.caption),
            ],
          ),
        ],
      );
    });
  }
}
