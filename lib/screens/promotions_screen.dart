import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/promotions_controller.dart';
import '../models/promotion_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';

class PromotionsScreen extends GetView<PromotionsController> {
  const PromotionsScreen({super.key});

  void _open([PromotionModel? deal]) => Get.to(
      () => PromotionFormScreen(controller: controller, existing: deal));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Deals'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _open,
        backgroundColor: const Color(MyColors.primary),
        foregroundColor: const Color(MyColors.onPrimary),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New deal'),
      ),
      body: LoadView<List<PromotionModel>>(
        controller: controller,
        builder: (deals) => [
          if (deals.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 80.h),
              child: Text('No deals yet. Make one to bring customers in.',
                  style: AppText.bodyMid, textAlign: TextAlign.center),
            ),
          for (final d in deals) ...[
            _DealCard(deal: d, controller: controller, onEdit: () => _open(d)),
            SizedBox(height: 12.h),
          ],
          SizedBox(height: 64.h), // clears the button
        ],
      ),
    );
  }
}

class _DealCard extends StatelessWidget {
  final PromotionModel deal;
  final PromotionsController controller;
  final VoidCallback onEdit;
  const _DealCard(
      {required this.deal, required this.controller, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final d = deal;
    return SectionCard(
      // A type this app doesn't know could be damaged by saving it.
      onTap: d.type == null ? null : onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(d.name, style: AppText.bodyMid)),
              Obx(() => Switch(
                    value: d.isActive,
                    onChanged: controller.isSaving.value
                        ? null
                        : (_) => controller.toggle(d),
                  )),
            ],
          ),
          Text(d.offer, style: AppText.price),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              Tag(
                  d.state,
                  Color(d.isRunning
                      ? MyColors.success
                      : d.state == 'Scheduled'
                          ? MyColors.accepted
                          : MyColors.grey500)),
              if (d.code != null) Tag('Code ${d.code}', _plain),
              if (d.minOrder > 0) Tag('From ${money(d.minOrder)}', _plain),
              if (d.maxDiscount != null)
                Tag('Up to ${money(d.maxDiscount!)}', _plain),
              if (d.usageCount > 0 || d.usageLimit != null)
                Tag(
                    d.usageLimit == null
                        ? 'Used ${d.usageCount} times'
                        : 'Used ${d.usageCount} of ${d.usageLimit}',
                    _plain),
            ],
          ),
          if (d.startsAt != null || d.endsAt != null) ...[
            SizedBox(height: 8.h),
            Text(
                switch ((d.startsAt, d.endsAt)) {
                  (final s?, final e?) =>
                    '${scheduleLabel(s)} to ${scheduleLabel(e)}',
                  (final s?, null) => 'From ${scheduleLabel(s)}',
                  (_, final e) => 'Until ${scheduleLabel(e!)}',
                },
                style: AppText.caption),
          ],
        ],
      ),
    );
  }

  static const _plain = Color(MyColors.grey500);
}

class PromotionFormScreen extends StatefulWidget {
  final PromotionsController controller;
  final PromotionModel? existing;
  const PromotionFormScreen(
      {super.key, required this.controller, this.existing});

  @override
  State<PromotionFormScreen> createState() => _PromotionFormScreenState();
}

class _PromotionFormScreenState extends State<PromotionFormScreen> {
  final _form = GlobalKey<FormState>();
  late final PromotionModel? _d = widget.existing;
  late PromotionType _type = _d?.type ?? PromotionType.percentage;
  late DateTime? _starts = _d?.startsAt;
  late DateTime? _ends = _d?.endsAt;

  late final _name = TextEditingController(text: _d?.name);
  late final _value = TextEditingController(text: _plain(_d?.value));
  late final _cap = TextEditingController(text: _plain(_d?.maxDiscount));
  late final _min = TextEditingController(
      text: (_d?.minOrder ?? 0) > 0 ? _plain(_d!.minOrder) : '');
  late final _code = TextEditingController(text: _d?.code);
  late final _limit = TextEditingController(text: _d?.usageLimit?.toString());

  /// 15.0 -> "15", 12.5 -> "12.5"
  static String _plain(double? v) => v == null
      ? ''
      : v == v.roundToDouble()
          ? '${v.toInt()}'
          : '$v';

  @override
  void dispose() {
    for (final c in [_name, _value, _cap, _min, _code, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_starts != null && _ends != null && !_ends!.isAfter(_starts!)) {
      Get.snackbar('Check the dates', 'The deal must end after it starts.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    widget.controller.saveDeal(
      promotionBody(
        name: _name.text.trim(),
        type: _type,
        value: typedNumber(_value),
        code: _code.text.trim(),
        minOrder: typedNumber(_min),
        maxDiscount: typedNumber(_cap),
        startsAt: _starts,
        endsAt: _ends,
        usageLimit: int.tryParse(_limit.text.trim()),
      ),
      id: _d?.id,
    );
  }

  Future<void> _delete() async {
    final yes = await confirm(
      title: 'Delete this deal?',
      message: 'Customers can no longer use it. Past orders keep their '
          'discount.',
      action: 'Delete',
    );
    if (yes) await widget.controller.delete(_d!);
  }

  static final _number = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
  static const _decimal = TextInputType.numberWithOptions(decimal: true);

  @override
  Widget build(BuildContext context) {
    final percentage = _type == PromotionType.percentage;
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar(_d == null ? 'New deal' : 'Edit deal', actions: [
        if (_d != null)
          IconButton(
              tooltip: 'Delete deal',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete),
      ]),
      body: Form(
        key: _form,
        child: ListView(
          padding: screenPadding,
          children: [
            SectionCard(
              title: 'The offer',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8.w,
                    children: [
                      for (final t in PromotionType.values)
                        ChoiceChip(
                          label: Text(t.label),
                          selected: t == _type,
                          onSelected: (_) => setState(() => _type = t),
                        ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  if (_type == PromotionType.buyOneGetOne)
                    Padding(
                      padding: EdgeInsets.only(bottom: 14.h),
                      child: const Hint('Every second one of the same dish in '
                          'the same size is free. Paid extras are still '
                          'charged on both.'),
                    ),
                  AppField(
                    label: 'Name customers see',
                    controller: _name,
                    hint: 'Weekend special',
                    maxLength: 80,
                    capitalization: TextCapitalization.sentences,
                    validator: requiredRule,
                  ),
                  if (_type.needsValue)
                    AppField(
                      key: ValueKey(_type), // its rule changes with the type
                      label: percentage ? 'Percent off' : 'Rupees off',
                      controller: _value,
                      keyboard: _decimal,
                      formatters: _number,
                      validator: percentage
                          ? numberRule(min: 1, max: 100)
                          : numberRule(min: 0.01, max: 999999),
                    ),
                  if (percentage)
                    AppField(
                      label: 'Most it can take off, in rupees (optional)',
                      controller: _cap,
                      keyboard: _decimal,
                      formatters: _number,
                      validator:
                          numberRule(min: 0.01, max: 999999, optional: true),
                    ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            SectionCard(
              title: 'Who can use it',
              child: Column(
                children: [
                  AppField(
                    label: 'Smallest order, in rupees (optional)',
                    controller: _min,
                    keyboard: _decimal,
                    formatters: _number,
                    validator: numberRule(max: 999999, optional: true),
                  ),
                  AppField(
                    label: 'Code (optional)',
                    controller: _code,
                    hint: 'WEEKEND20',
                    helper: 'Leave empty to apply the deal by itself.',
                    maxLength: 40,
                    capitalization: TextCapitalization.characters,
                    formatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'[A-Za-z0-9_-]')),
                    ],
                  ),
                  AppField(
                    label: 'How many times in total (optional)',
                    controller: _limit,
                    keyboard: TextInputType.number,
                    formatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: numberRule(min: 1, optional: true),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            SectionCard(
              title: 'When',
              child: Column(
                children: [
                  _WhenRow(
                    label: 'Starts',
                    empty: 'Right away',
                    value: _starts,
                    onPicked: (v) => setState(() => _starts = v),
                  ),
                  _WhenRow(
                    label: 'Ends',
                    empty: 'When I stop it',
                    value: _ends,
                    first: _starts,
                    onPicked: (v) => setState(() => _ends = v),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
            Obx(() => PrimaryButton(
                  label: _d == null ? 'Create deal' : 'Save',
                  busy: widget.controller.isSaving.value,
                  onPressed: _save,
                )),
          ],
        ),
      ),
    );
  }
}

class _WhenRow extends StatelessWidget {
  final String label;
  final String empty;
  final DateTime? value;
  final DateTime? first;
  final ValueChanged<DateTime?> onPicked;
  const _WhenRow({
    required this.label,
    required this.empty,
    required this.value,
    required this.onPicked,
    this.first,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppText.small)),
        TextButton(
          onPressed: () async {
            final now = DateTime.now();
            final picked = await pickDateTime(context,
                initial: value,
                first: first != null && first!.isAfter(now) ? first : now);
            if (picked != null) onPicked(picked);
          },
          child: Text(value == null ? empty : scheduleLabel(value!)),
        ),
        if (value != null)
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () => onPicked(null),
          ),
      ],
    );
  }
}
