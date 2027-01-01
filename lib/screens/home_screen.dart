import 'dart:ui' show ImageFilter;

import 'package:devstine_merchant/controllers/HomeController.dart';
import 'package:devstine_merchant/controllers/NotificationsController.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import '../models/outlet_model.dart';
import '../models/user_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/formatters.dart';
import '../utils/app_text_styles.dart';
import '../widgets/common.dart';
import 'outlet_screen.dart';

String _titleCase(String s) => s
    .split('_')
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

String _money(num value, String currency) => money(value, currency);

String _greetingWord() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(MyColors.scaffold),
        body: Obx(() {
          final me = controller.me;
          final isLoading = controller.isLoading.value;
          final error = controller.error.value;

          if (isLoading && me == null) {
            return const _DashboardSkeleton();
          }

          if (error.isNotEmpty && me == null) {
            return _ErrorState(message: error, onRetry: controller.fetchMe);
          }

          if (me == null) {
            return _ErrorState(
              message: 'No dashboard data available.',
              onRetry: controller.fetchMe,
            );
          }

          return RefreshIndicator(
            color: const Color(MyColors.primary),
            displacement: 72.h,
            onRefresh: controller.fetchMe,
            child: ListView(
              padding: EdgeInsets.only(bottom: 28.h),
              children: [
                _HeroHeader(
                  user: me,
                  totals: me.totals,
                  onLogout: () => _confirmLogout(context),
                  onNotifications: () => Get.toNamed(AppRoutes.notifications),
                ),
                SizedBox(height: 18.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: _LiveNowRow(totals: me.totals),
                ),
                SizedBox(height: 26.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Row(
                    children: [
                      Text('Your Outlets', style: AppText.h3),
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: const Color(MyColors.primary)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          '${me.outlets.length}',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(MyColors.primaryInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
                if (me.outlets.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: const _EmptyOutlets(),
                  )
                else
                  ...me.outlets.map(
                    (o) => Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
                      child: _OutletCard(outlet: o),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    Get.dialog(
      AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52.w,
              height: 52.w,
              decoration: BoxDecoration(
                color: const Color(MyColors.error).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.logout_rounded,
                  color: Color(MyColors.error), size: 24),
            ),
            SizedBox(height: 14.h),
            const Text('Log out'),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out of your account?',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          const TextButton(onPressed: closeTop, child: Text('Cancel')),
          TextButton(
            onPressed: () {
              closeTop();
              Get.find<HomeController>().logout();
            },
            child: const Text('Log out',
                style: TextStyle(
                    color: Color(MyColors.error), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

// ── Hero header ─────────────────────────────────────────────────────────────
class _HeroHeader extends StatelessWidget {
  final UserModel user;
  final DashboardTotals totals;
  final VoidCallback onLogout;
  final VoidCallback onNotifications;

  const _HeroHeader({
    required this.user,
    required this.totals,
    required this.onLogout,
    required this.onNotifications,
  });

  @override
  Widget build(BuildContext context) {
    final initial = user.firstName.isNotEmpty
        ? user.firstName[0].toUpperCase()
        : (user.name.isNotEmpty ? user.name[0].toUpperCase() : '?');

    return Container(
      padding: EdgeInsets.fromLTRB(
        20.w,
        MediaQuery.of(context).padding.top + 14.h,
        20.w,
        24.h,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(MyColors.primaryLight),
            Color(MyColors.primary),
            Color(MyColors.primaryDeep),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30.r),
          bottomRight: Radius.circular(30.r),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(MyColors.primary).withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tooltip(
                message: 'Your account',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Get.toNamed(AppRoutes.account),
                  child: Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: Colors.white.withValues(alpha: 0.4)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: user.avatarUrl?.isNotEmpty == true
                        ? CachedNetworkImage(
                            imageUrl: user.avatarUrl!,
                            width: 48.w,
                            height: 48.w,
                            fit: BoxFit.cover)
                        : Text(
                      initial,
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(MyColors.onPrimary),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_greetingWord()}, ${user.firstName.isNotEmpty ? user.firstName : user.name}',
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(MyColors.onPrimary),
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      '${_titleCase(user.role)} · ${DateFormat('EEE, d MMM').format(DateTime.now())}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: const Color(MyColors.onPrimary).withValues(alpha: 0.8),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Obx(() => _GlassIconButton(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'Notifications',
                    onTap: onNotifications,
                    badge: Get.find<NotificationsController>().unreadCount.value,
                  )),
              SizedBox(width: 8.w),
              _GlassIconButton(
                icon: Icons.logout_rounded,
                tooltip: 'Log out',
                onTap: onLogout,
              ),
            ],
          ),
          if (!user.emailVerified) ...[
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mail_outline_rounded,
                      color: Color(MyColors.onPrimary), size: 14),
                  SizedBox(width: 6.w),
                  Text('Email not verified',
                      style: TextStyle(fontSize: 11.sp, color: const Color(MyColors.onPrimary))),
                ],
              ),
            ),
          ],
          SizedBox(height: 20.h),
          _RevenueGlassCard(totals: totals),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badge;

  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: onTap,
          child: SizedBox(
            width: 42.w,
            height: 42.w,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: const Color(MyColors.onPrimary), size: 19.sp),
                if (badge > 0)
                  Positioned(
                    top: 6.h,
                    right: 6.w,
                    child: Container(
                      constraints: BoxConstraints(minWidth: 16.w),
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      decoration: BoxDecoration(
                        color: const Color(MyColors.brandRed),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Frosted revenue card ─────────────────────────────────────────────────────
class _RevenueGlassCard extends StatelessWidget {
  final DashboardTotals totals;
  const _RevenueGlassCard({required this.totals});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22.r),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.trending_up_rounded,
                      color: const Color(MyColors.onPrimary).withValues(alpha: 0.8), size: 16.sp),
                  SizedBox(width: 6.w),
                  Text(
                    "Today's gross revenue",
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: const Color(MyColors.onPrimary).withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    currencySymbol(totals.currency),
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(MyColors.onPrimary).withValues(alpha: 0.75),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: _CountUpText(
                      value: totals.gross,
                      format: formatAmount,
                      style: TextStyle(
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(MyColors.onPrimary),
                        letterSpacing: -1,
                        height: 1.05,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              Container(height: 1, color: const Color(MyColors.onPrimary).withValues(alpha: 0.15)),
              SizedBox(height: 14.h),
              Row(
                children: [
                  _GlassMetric(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'You earn',
                    value: _money(totals.youEarn, totals.currency),
                  ),
                  Container(
                    width: 1,
                    height: 30.h,
                    color: const Color(MyColors.onPrimary).withValues(alpha: 0.15),
                  ),
                  _GlassMetric(
                    icon: Icons.receipt_long_rounded,
                    label: 'Orders today',
                    value: '${totals.orders}',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _GlassMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon,
                    color: const Color(MyColors.onPrimary).withValues(alpha: 0.75), size: 13.sp),
                SizedBox(width: 5.w),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: const Color(MyColors.onPrimary).withValues(alpha: 0.75),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            SizedBox(height: 5.h),
            Text(
              value,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
                color: const Color(MyColors.onPrimary),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Live-now tiles ───────────────────────────────────────────────────────────
class _LiveNowRow extends StatelessWidget {
  final DashboardTotals totals;
  const _LiveNowRow({required this.totals});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatTile(
              label: 'Awaiting response',
              value: totals.awaitingResponse,
              icon: Icons.hourglass_top_rounded,
              color: const Color(MyColors.error),
              urgent: totals.awaitingResponse > 0,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: _StatTile(
              label: 'In progress',
              value: totals.inProgress,
              icon: Icons.local_shipping_rounded,
              color: const Color(MyColors.dispatched),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final bool urgent;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.urgent = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: urgent
            ? color.withValues(alpha: 0.07)
            : const Color(MyColors.surface),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: urgent
              ? color.withValues(alpha: 0.3)
              : const Color(MyColors.border),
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
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: color, size: 16.sp),
              ),
              const Spacer(),
              if (urgent)
                Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: color.withValues(alpha: 0.5), blurRadius: 6),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.h),
          _CountUpText(
            value: value,
            format: (v) => v.toStringAsFixed(0),
            style: TextStyle(
              fontSize: 26.sp,
              fontWeight: FontWeight.w800,
              color: urgent ? color : const Color(MyColors.base),
              letterSpacing: -0.5,
              height: 1,
            ),
          ),
          SizedBox(height: 4.h),
          Text(label, style: AppText.caption, maxLines: 1),
        ],
      ),
    );
  }
}

// ── Count-up number ──────────────────────────────────────────────────────────
class _CountUpText extends StatelessWidget {
  final num value;
  final String Function(num) format;
  final TextStyle style;

  const _CountUpText({
    required this.value,
    required this.format,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(
        format(v),
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ── Outlet card ──────────────────────────────────────────────────────────────
class _OutletCard extends StatelessWidget {
  final OutletModel outlet;
  const _OutletCard({required this.outlet});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();
    final statusColor = outlet.isLive
        ? const Color(MyColors.success)
        : const Color(MyColors.grey500);
    final openColor = outlet.isOpen
        ? const Color(MyColors.success)
        : const Color(MyColors.grey500);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: () => Get.toNamed(AppRoutes.orders, arguments: outlet.id),
        child: Container(
          padding: EdgeInsets.all(16.r),
          decoration: BoxDecoration(
            color: const Color(MyColors.surface),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: const Color(MyColors.border)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46.w,
                    height: 46.w,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(MyColors.primary).withValues(alpha: 0.14),
                          const Color(MyColors.primaryDeep)
                              .withValues(alpha: 0.10),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.storefront_rounded,
                        color: const Color(MyColors.primary), size: 22.sp),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          outlet.name,
                          style: AppText.h3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 5.h),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: openColor,
                                shape: BoxShape.circle,
                                boxShadow: outlet.isOpen
                                    ? [
                                        BoxShadow(
                                          color:
                                              openColor.withValues(alpha: 0.5),
                                          blurRadius: 6,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              outlet.isOpen ? 'Open now' : 'Closed',
                              style: AppText.small,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      _titleCase(outlet.status),
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (!outlet.isOpen && outlet.closedReason != null) ...[
                SizedBox(height: 12.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
                  decoration: BoxDecoration(
                    color:
                        const Color(MyColors.warning).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: const Color(MyColors.warning), size: 15.sp),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(outlet.closedReason!, style: AppText.small),
                      ),
                    ],
                  ),
                ),
              ],
              // Go-live publishes a draft outlet; needs outlet.manage.
              if (outlet.status == 'draft' && outlet.canManageOutlet) ...[
                SizedBox(height: 12.h),
                Obx(() {
                  final isGoingLive =
                      controller.goingLiveOutletIds.contains(outlet.id);
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: isGoingLive
                          ? null
                          : () => controller.goLive(outlet.id),
                      icon: isGoingLive
                          ? SizedBox(
                              width: 16.w,
                              height: 16.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(MyColors.onPrimary),
                              ),
                            )
                          : Icon(Icons.power_settings_new_rounded, size: 18.sp),
                      label: Text(isGoingLive ? 'Going live...' : 'Go Live'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(MyColors.primary),
                        foregroundColor: const Color(MyColors.onPrimary),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  );
                }),
              ],
              SizedBox(height: 14.h),
              Container(
                padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 8.w),
                decoration: BoxDecoration(
                  color: const Color(MyColors.scaffold),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    _MiniStat('Orders', '${outlet.today.orders}'),
                    _MiniDivider(),
                    _MiniStat('Delivered', '${outlet.today.delivered}'),
                    _MiniDivider(),
                    _MiniStat('Rejected', '${outlet.today.rejected}'),
                    _MiniDivider(),
                    _MiniStat(
                        'Gross', _money(outlet.today.gross, outlet.currency)),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Icon(Icons.star_rounded,
                      color: const Color(MyColors.warning), size: 18.sp),
                  SizedBox(width: 4.w),
                  Text(
                    outlet.rating.average != null
                        ? outlet.rating.average!.toStringAsFixed(1)
                        : 'No ratings yet',
                    style: AppText.bodyMid,
                  ),
                  if (outlet.rating.count > 0) ...[
                    SizedBox(width: 4.w),
                    Text('(${outlet.rating.count})', style: AppText.small),
                  ],
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6.w,
                      runSpacing: 6.h,
                      children: [
                        if (outlet.now.awaitingResponse > 0)
                          _AttentionChip(
                            label: '${outlet.now.awaitingResponse} awaiting',
                            color: const Color(MyColors.error),
                          ),
                        if (outlet.attention.unansweredReviews > 0)
                          _AttentionChip(
                            label:
                                '${outlet.attention.unansweredReviews} unanswered',
                            color: const Color(MyColors.warning),
                          ),
                        if (outlet.attention.soldOutDishes > 0)
                          _AttentionChip(
                            label: '${outlet.attention.soldOutDishes} sold out',
                            color: const Color(MyColors.error),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: _CardAction(
                      icon: Icons.receipt_long_rounded,
                      label: outlet.now.awaitingResponse > 0
                          ? 'Orders (${outlet.now.awaitingResponse} new)'
                          : 'Live orders',
                      filled: true,
                      onTap: () =>
                          Get.toNamed(AppRoutes.orders, arguments: outlet.id),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _CardAction(
                      icon: Icons.restaurant_menu_rounded,
                      label: 'Menu',
                      onTap: () =>
                          Get.toNamed(AppRoutes.menu, arguments: outlet.id),
                    ),
                  ),
                ],
              ),
              if (OutletScreen.isUseful(outlet)) ...[
                SizedBox(height: 10.h),
                _CardAction(
                  icon: Icons.tune_rounded,
                  label: 'Manage outlet',
                  onTap: () =>
                      Get.toNamed(AppRoutes.outlet, arguments: outlet.id),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _CardAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled
        ? const Color(MyColors.onPrimary)
        : const Color(MyColors.primaryInk);
    return Material(
      color: filled ? const Color(MyColors.primary) : Colors.transparent,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 11.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: filled
                ? null
                : Border.all(color: const Color(MyColors.border)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16.sp, color: fg),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.small.copyWith(
                      fontWeight: FontWeight.w600,
                      color: fg,
                    )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 26.h,
        color: const Color(MyColors.border),
      );
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: const Color(MyColors.base),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          SizedBox(height: 3.h),
          Text(label, style: AppText.caption, maxLines: 1),
        ],
      ),
    );
  }
}

class _AttentionChip extends StatelessWidget {
  final String label;
  final Color color;
  const _AttentionChip({required this.label, required this.color});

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

// ── Empty / error / loading states ──────────────────────────────────────────
class _EmptyOutlets extends StatelessWidget {
  const _EmptyOutlets();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(28.r),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(MyColors.surface),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(MyColors.border)),
      ),
      child: Column(
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: const Color(MyColors.primary).withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.storefront_outlined,
                size: 28.sp, color: const Color(MyColors.primary)),
          ),
          SizedBox(height: 14.h),
          Text('No outlets yet', style: AppText.bodyMid),
          SizedBox(height: 4.h),
          Text('Your outlets will show up here once added.',
              style: AppText.small, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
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
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(MyColors.grey100),
      highlightColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.only(bottom: 24.h),
        children: [
          Container(
            height: 260.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30.r),
                bottomRight: Radius.circular(30.r),
              ),
            ),
          ),
          SizedBox(height: 18.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Row(
              children: [
                Expanded(child: _SkeletonBox(height: 118.h, radius: 18.r)),
                SizedBox(width: 12.w),
                Expanded(child: _SkeletonBox(height: 118.h, radius: 18.r)),
              ],
            ),
          ),
          SizedBox(height: 26.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: _SkeletonBox(height: 200.h, radius: 20.r),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double height;
  final double radius;
  const _SkeletonBox({required this.height, required this.radius});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}
