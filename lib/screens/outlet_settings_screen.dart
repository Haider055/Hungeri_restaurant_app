import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/outlet_settings_controller.dart';
import '../models/outlet_settings_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../widgets/common.dart';
import '../widgets/photo_picker.dart';

class OutletSettingsScreen extends GetView<OutletSettingsController> {
  const OutletSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Settings'),
      body: LoadView<OutletSettings>(
        controller: controller,
        builder: (s) => [
          SectionCard(
            title: 'Photos',
            child: Obx(() {
              final busy = controller.isSaving.value;
              return Column(
                children: [
                  PhotoField(
                    label: 'Logo',
                    hint: 'Square, at least 200 × 200',
                    url: s.logoUrl,
                    aspect: 1,
                    width: 84.w,
                    busy: busy,
                    onPicked: (f) => controller.uploadPhoto('logo', f),
                    onRemove: () => controller.removePhoto('logo'),
                  ),
                  PhotoField(
                    label: 'Banner',
                    hint: 'Wide, at least 800 × 300',
                    url: s.coverUrl,
                    aspect: 8 / 3,
                    width: 132.w,
                    busy: busy,
                    onPicked: (f) => controller.uploadPhoto('cover', f),
                    onRemove: () => controller.removePhoto('cover'),
                  ),
                ],
              );
            }),
          ),
          SizedBox(height: 12.h),
          _SettingsForm(settings: s, controller: controller),
        ],
      ),
    );
  }
}

class _SettingsForm extends StatefulWidget {
  final OutletSettings settings;
  final OutletSettingsController controller;
  const _SettingsForm({required this.settings, required this.controller});

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _form = GlobalKey<FormState>();

  static const _texts = [
    'name',
    'legal_name',
    'description',
    'phone_e164',
    'email',
    'address_line1',
    'address_line2',
    'area',
    'city',
    'postal_code',
  ];
  static const _numbers = [
    'prep_time_minutes',
    'delivery_fee',
    'packaging_fee',
    'min_order_amount',
    'delivery_radius_km',
  ];

  late final Map<String, TextEditingController> _c = {
    for (final k in _texts)
      k: TextEditingController(text: widget.settings.text(k)),
    for (final k in _numbers)
      k: TextEditingController(text: widget.settings.number(k)),
    'cuisines': TextEditingController(text: widget.settings.cuisines.join(', ')),
  };
  late bool _autoAccept = widget.settings.autoAccept;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _cuisines => _c['cuisines']!
      .text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  void _save() {
    if (!_form.currentState!.validate()) {
      Get.snackbar('Check the form', 'Something is missing or not right.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    widget.controller.saveSettings({
      for (final k in _texts)
        k: _c[k]!.text.trim().isEmpty ? null : _c[k]!.text.trim(),
      for (final k in _numbers)
        k: k == 'prep_time_minutes'
            ? int.parse(_c[k]!.text.trim())
            : typedNumber(_c[k]!),
      'cuisines': _cuisines,
      'auto_accept_orders': _autoAccept,
    });
  }

  static const _decimal = TextInputType.numberWithOptions(decimal: true);
  static final _digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];

  Widget _field(String key, String label,
          {int? max,
          int lines = 1,
          String? hint,
          String? helper,
          TextInputType? keyboard,
          String? Function(String?)? rule,
          TextCapitalization caps = TextCapitalization.words}) =>
      AppField(
          label: label,
          controller: _c[key]!,
          maxLength: max,
          maxLines: lines,
          hint: hint,
          helper: helper,
          keyboard: keyboard,
          validator: rule,
          formatters: keyboard == _decimal ? _digits : null,
          capitalization: caps);

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: 12.h);
    return Form(
      key: _form,
      child: Column(
        children: [
          SectionCard(
            title: 'About',
            child: Column(children: [
              _field('name', 'Name customers see', max: 120, rule: requiredRule),
              _field('description', 'Description',
                  max: 600, lines: 3, caps: TextCapitalization.sentences),
              _field('cuisines', 'Cuisines',
                  hint: 'Fast food, Burgers',
                  helper: 'Up to 10, with commas between them.',
                  rule: (_) => _cuisines.length > 10
                      ? 'At most 10.'
                      : _cuisines.any((c) => c.length > 40)
                          ? 'Each one can be 40 letters at most.'
                          : null),
              _field('legal_name', 'Registered business name', max: 160),
            ]),
          ),
          gap,
          SectionCard(
            title: 'Orders and delivery',
            child: Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Accept orders by itself', style: AppText.bodyMid),
                subtitle: Text('New orders go straight to cooking',
                    style: AppText.caption),
                value: _autoAccept,
                onChanged: (v) => setState(() => _autoAccept = v),
              ),
              SizedBox(height: 8.h),
              _field('prep_time_minutes', 'Usual cooking time, in minutes',
                  keyboard: TextInputType.number, rule: (t) {
                final n = int.tryParse((t ?? '').trim());
                return n == null || n < 5 || n > 180
                    ? 'A whole number from 5 to 180.'
                    : null;
              }),
              _field('min_order_amount', 'Smallest order, in rupees',
                  keyboard: _decimal, rule: numberRule(max: 99999)),
              _field('delivery_fee', 'Delivery fee, in rupees',
                  keyboard: _decimal, rule: numberRule(max: 99999)),
              _field('packaging_fee', 'Packaging fee, in rupees',
                  keyboard: _decimal, rule: numberRule(max: 99999)),
              _field('delivery_radius_km', 'How far you deliver, in km',
                  keyboard: _decimal,
                  helper: 'Empty uses Hungeri’s usual '
                      '${widget.settings.defaultRadius} km.',
                  rule: numberRule(min: 0.5, max: 30, optional: true)),
            ]),
          ),
          gap,
          SectionCard(
            title: 'Contact and address',
            child: Column(children: [
              _field('phone_e164', 'Restaurant phone',
                  max: 20, keyboard: TextInputType.phone),
              _field('email', 'Email',
                  max: 255,
                  keyboard: TextInputType.emailAddress,
                  caps: TextCapitalization.none,
                  rule: (t) => (t ?? '').trim().isEmpty ? null : emailRule(t)),
              _field('address_line1', 'Address', max: 160),
              _field('address_line2', 'Address, second line', max: 160),
              _field('area', 'Area', max: 80),
              _field('city', 'City', max: 80),
              _field('postal_code', 'Postal code',
                  max: 20, keyboard: TextInputType.number),
              const Hint('The pin on the map, which decides who you can '
                  'deliver to, is moved in the partner portal on the web.'),
            ]),
          ),
          SizedBox(height: 20.h),
          Obx(() => PrimaryButton(
              label: 'Save settings',
              busy: widget.controller.isSaving.value,
              onPressed: _save)),
          SizedBox(height: 8.h),
          Text('Hungeri is told about changes you make here.',
              style: AppText.caption),
        ],
      ),
    );
  }
}
