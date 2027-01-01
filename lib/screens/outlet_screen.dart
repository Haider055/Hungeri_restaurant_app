import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../models/outlet_model.dart';
import '../services/session_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

/// Everything about one outlet besides its board and menu. Each row needs the
/// ability the server checks for, so nobody is led to a refusal.
class OutletScreen extends StatelessWidget {
  final String outletId;
  const OutletScreen({super.key, required this.outletId});

  /// Whether there is anything here for this person.
  static bool isUseful(OutletModel o) => _rows.any((r) => o.can(r.ability));

  static const _rows = <_Row>[
    _Row('finance.view', Icons.payments_outlined, 'Payouts',
        'Weekly statements and what you are owed', AppRoutes.payouts),
    _Row('reports.view', Icons.bar_chart_rounded, 'Reports',
        'Sales, top dishes and lost orders', AppRoutes.reports),
    _Row('reviews.reply', Icons.star_outline_rounded, 'Reviews',
        'Read and answer customers', AppRoutes.reviews),
    _Row('promotions.manage', Icons.local_offer_outlined, 'Deals',
        'Discounts, free delivery, buy one get one', AppRoutes.promotions),
    _Row('hours.manage', Icons.schedule_rounded, 'Opening hours',
        'Your week, and days off', AppRoutes.hours),
    _Row('staff.manage', Icons.group_outlined, 'Team',
        'Who can sign in, and what they can do', AppRoutes.team),
    _Row('outlet.manage', Icons.settings_outlined, 'Settings',
        'Photos, fees, delivery area and contact details',
        AppRoutes.outletSettings),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final o = SessionService.instance.outlet(outletId);
      return Scaffold(
        backgroundColor: const Color(MyColors.scaffold),
        appBar: plainAppBar(o?.name ?? 'Outlet'),
        body: o == null
            ? const CentredMessage(
                icon: Icons.storefront_outlined,
                label: 'You no longer have access to this outlet.')
            : ListView(
                padding: screenPadding,
                children: [
                  if (o.lastPayout case final p? when o.can('finance.view')) ...[
                    SectionCard(
                      title: 'Last payout',
                      onTap: () =>
                          Get.toNamed(AppRoutes.payouts, arguments: o.id),
                      child: Column(
                        children: [
                          ValueRow(p.period, signedMoney(p.net, p.currency),
                              bold: true),
                          ValueRow('Status', p.statusLabel),
                        ],
                      ),
                    ),
                    SizedBox(height: 12.h),
                  ],
                  SectionCard(
                    child: Column(
                      children: [
                        for (final r in _rows)
                          if (o.can(r.ability))
                            _RowTile(row: r, outlet: o),
                      ],
                    ),
                  ),
                ],
              ),
      );
    });
  }
}

class _Row {
  final String ability;
  final IconData icon;
  final String title;
  final String hint;
  final String route;
  const _Row(this.ability, this.icon, this.title, this.hint, this.route);
}

class _RowTile extends StatelessWidget {
  final _Row row;
  final OutletModel outlet;
  const _RowTile({required this.row, required this.outlet});

  @override
  Widget build(BuildContext context) {
    final waiting = row.route == AppRoutes.reviews
        ? outlet.attention.unansweredReviews
        : 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(row.icon, color: const Color(MyColors.primaryInk)),
      title: Text(row.title, style: AppText.bodyMid),
      subtitle: Text(
          waiting > 0 ? '$waiting waiting for a reply' : row.hint,
          style: AppText.caption),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: Color(MyColors.grey500)),
      onTap: () => Get.toNamed(row.route, arguments: outlet.id),
    );
  }
}
