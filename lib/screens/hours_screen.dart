import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/hours_controller.dart';
import '../models/week_hours_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class HoursScreen extends GetView<HoursController> {
  const HoursScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() => PopScope(
          canPop: !controller.changed.value,
          onPopInvokedWithResult: (popped, _) async {
            if (popped) return;
            final leave = await confirm(
                title: 'Leave without saving?',
                message: 'Your changes to the opening hours will be lost.',
                action: 'Leave');
            if (leave) closeTop();
          },
          child: Scaffold(
            backgroundColor: const Color(MyColors.scaffold),
            appBar: plainAppBar('Opening hours'),
            bottomNavigationBar: controller.changed.value
                ? SafeArea(
                    minimum: EdgeInsets.all(16.r),
                    child: PrimaryButton(
                        label: 'Save opening hours',
                        busy: controller.isSaving.value,
                        onPressed: _save),
                  )
                : null,
            body: LoadView<WeekHours>(
              controller: controller,
              builder: (week) => [
                if (week.isEmpty) ...[
                  const Hint('No hours are set, so customers can order at any '
                      'time of day.'),
                  SizedBox(height: 12.h),
                ],
                SectionCard(
                  title: 'Every week',
                  child: Column(
                    children: [
                      for (final d in week.days)
                        _DayRow(day: d, controller: controller),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
                _ClosuresCard(controller: controller),
              ],
            ),
          ),
        ));
  }

  Future<void> _save() async {
    // No shifts at all means "always open" to the server, not "closed".
    if (controller.data.value!.isEmpty &&
        !await confirm(
            title: 'Open all the time?',
            message: 'With no hours set, customers can order day and night. '
                'To close for a while, add a day off instead.',
            action: 'Save anyway')) {
      return;
    }
    await controller.saveWeek();
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

Future<Shift?> _pickShift(BuildContext context, [Shift? old]) async {
  TimeOfDay time(String? hhmm, int fallback) => hhmm == null
      ? TimeOfDay(hour: fallback, minute: 0)
      : TimeOfDay(
          hour: int.parse(hhmm.split(':')[0]),
          minute: int.parse(hhmm.split(':')[1]));
  final opens = await showTimePicker(
      context: context,
      helpText: 'Opens at',
      initialTime: time(old?.opensAt, 11));
  if (opens == null || !context.mounted) return null;
  final closes = await showTimePicker(
      context: context,
      helpText: 'Closes at',
      initialTime: time(old?.closesAt, 23));
  if (closes == null) return null;
  return Shift('${_two(opens.hour)}:${_two(opens.minute)}',
      '${_two(closes.hour)}:${_two(closes.minute)}');
}

class _DayRow extends StatelessWidget {
  final DayHours day;
  final HoursController controller;
  const _DayRow({required this.day, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92.w,
            child: Padding(
              padding: EdgeInsets.only(top: 12.h),
              child: Text(day.name, style: AppText.small),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (day.shifts.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 12.h),
                    child: Text('Closed', style: AppText.small),
                  ),
                for (final s in day.shifts) ...[
                  InputChip(
                    label: Text(s.label),
                    onPressed: () async {
                      final edited = await _pickShift(context, s);
                      if (edited != null) {
                        controller.setDay(day, [
                          for (final old in day.shifts)
                            identical(old, s) ? edited : old
                        ]);
                      }
                    },
                    deleteButtonTooltipMessage: 'Remove',
                    onDeleted: () => controller.setDay(day, [
                      for (final old in day.shifts)
                        if (!identical(old, s)) old
                    ]),
                  ),
                  if (s.pastMidnight)
                    Text('Closes the next day', style: AppText.caption),
                ],
              ],
            ),
          ),
          PopupMenuButton<bool>(
            tooltip: 'Change ${day.name}',
            icon: const Icon(Icons.more_vert_rounded,
                color: Color(MyColors.grey500)),
            onSelected: (add) async {
              if (!add) return controller.useEveryDay(day);
              final shift = await _pickShift(context);
              if (shift != null) {
                controller.setDay(day, [...day.shifts, shift]);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: true, child: Text('Add hours')),
              if (day.shifts.isNotEmpty)
                const PopupMenuItem(
                    value: false, child: Text('Use these hours every day')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClosuresCard extends StatelessWidget {
  final HoursController controller;
  const _ClosuresCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Days off',
      child: Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (controller.closures.isEmpty)
                Text('Closing for a holiday? Customers see you as closed for '
                    'that time.', style: AppText.small),
              for (final c in controller.closures)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                      '${c.startsAt == null ? '' : scheduleLabel(c.startsAt!)}'
                      ' to ${c.endsAt == null ? '' : scheduleLabel(c.endsAt!)}',
                      style: AppText.small
                          .copyWith(color: const Color(MyColors.base))),
                  subtitle: Text(
                      [
                        if (c.isActive) 'Closed now',
                        if (c.reason?.isNotEmpty == true) c.reason!,
                      ].join(' · '),
                      style: AppText.caption),
                  trailing: IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      if (await confirm(
                          title: 'Remove this day off?',
                          message: 'Your usual hours apply again.',
                          action: 'Remove')) {
                        await controller.deleteClosure(c);
                      }
                    },
                  ),
                ),
              TextButton.icon(
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add a day off'),
                onPressed: () => Get.bottomSheet(
                  _ClosureSheet(controller: controller),
                  backgroundColor: const Color(MyColors.surface),
                  isScrollControlled: true,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20.r))),
                ),
              ),
            ],
          )),
    );
  }
}

class _ClosureSheet extends StatefulWidget {
  final HoursController controller;
  const _ClosureSheet({required this.controller});

  @override
  State<_ClosureSheet> createState() => _ClosureSheetState();
}

class _ClosureSheetState extends State<_ClosureSheet> {
  // Tomorrow, the whole day, unless changed.
  late DateTime _from;
  late DateTime _to;
  final _reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = DateTime(now.year, now.month, now.day + 1);
    _to = DateTime(now.year, now.month, now.day + 1, 23, 59);
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Widget _when(String label, DateTime value, ValueChanged<DateTime> onPicked) =>
      Row(
        children: [
          Expanded(child: Text(label, style: AppText.small)),
          TextButton(
            onPressed: () async {
              final now = DateTime.now();
              final v = await pickDateTime(context,
                  initial: value,
                  first: DateTime(now.year, now.month, now.day));
              if (v != null) setState(() => onPicked(v));
            },
            child: Text(scheduleLabel(value)),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final valid = _to.isAfter(_from);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            16.w, 20.h, 16.w, 16.h + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add a day off', style: AppText.h3),
            SizedBox(height: 8.h),
            _when('Closed from', _from, (v) => _from = v),
            _when('Open again after', _to, (v) => _to = v),
            if (!valid)
              const Hint('The end must be after the start.',
                  color: Color(MyColors.error)),
            SizedBox(height: 8.h),
            AppField(
                label: 'Reason (optional)',
                controller: _reason,
                hint: 'Eid holiday',
                maxLength: 120,
                capitalization: TextCapitalization.sentences),
            Obx(() => PrimaryButton(
                  label: 'Close for this time',
                  busy: widget.controller.isSaving.value,
                  onPressed: valid
                      ? () => widget.controller
                          .addClosure(_from, _to, _reason.text.trim())
                      : null,
                )),
          ],
        ),
      ),
    );
  }
}
