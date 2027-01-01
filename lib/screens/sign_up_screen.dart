import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/LoginController.dart';
import '../controllers/sign_up_controller.dart';
import '../models/registration_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/app_text_styles.dart';
import '../widgets/common.dart';

Future<void> _openWeb() async {
  final ok = await launchUrl(Uri.parse(AppConstants.webSignUpUrl),
      mode: LaunchMode.externalApplication);
  if (!ok) {
    Get.snackbar('Could not open your browser', AppConstants.webSignUpUrl,
        snackPosition: SnackPosition.BOTTOM);
  }
}

/// Applying to sell on Hungeri, and how that application is going.
class SignUpScreen extends GetView<SignUpController> {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Sell on Hungeri'),
      body: LoadView<SignUpSetup>(
        controller: controller,
        builder: (setup) {
          final sent = controller.sent.value;
          return [
            if (sent != null)
              _Status(sent, controller)
            else if (setup.needsSms) ...[
              Text('We check your phone number by SMS, which happens on our '
                  'website. It takes a few minutes.', style: AppText.body),
              SizedBox(height: 20.h),
              const PrimaryButton(label: 'Continue on the web', onPressed: _openWeb),
            ] else
              _ApplyForm(controller: controller, types: setup.types),
          ];
        },
      ),
    );
  }
}

class _Status extends StatelessWidget {
  final RegistrationModel r;
  final SignUpController controller;
  const _Status(this.r, this.controller);

  @override
  Widget build(BuildContext context) {
    final (icon, title, text) = r.isApproved
        ? (
            Icons.check_circle_outline_rounded,
            'You’re approved',
            'Sign in with your phone number and password.'
          )
        : r.isRejected
            ? (
                Icons.cancel_outlined,
                'Not approved',
                'Hungeri did not approve this application. Contact support, '
                    'or send a new one.'
              )
            : r.isUnfinished
                ? (
                    Icons.pending_outlined,
                    'Not finished yet',
                    'A few steps are left. Continue on our website.'
                  )
                : (
                    Icons.hourglass_top_rounded,
                    'We’re looking at it',
                    'Hungeri is checking your application. You can sign in as '
                        'soon as it is approved. Pull down to check again.'
                  );
    return Column(
      children: [
        SizedBox(height: 48.h),
        Icon(icon, size: 56.sp, color: const Color(MyColors.primaryInk)),
        SizedBox(height: 16.h),
        Text(r.businessName, style: AppText.small),
        Text(title, style: AppText.h2, textAlign: TextAlign.center),
        SizedBox(height: 8.h),
        Text(text, style: AppText.body, textAlign: TextAlign.center),
        SizedBox(height: 24.h),
        if (r.isApproved)
          const PrimaryButton(label: 'Sign in', onPressed: closeTop)
        else if (r.isUnfinished)
          const PrimaryButton(label: 'Continue on the web', onPressed: _openWeb),
        if (!r.isApproved)
          TextButton(
              onPressed: () async {
                if (await confirm(
                    title: 'Send another application?',
                    message: 'This phone stops showing the one you sent. '
                        'Hungeri still has it.',
                    action: 'Start again')) {
                  await controller.startAgain();
                }
              },
              child: const Text('Send another application')),
      ],
    );
  }
}

class _ApplyForm extends StatefulWidget {
  final SignUpController controller;
  final List<(String, String)> types;
  const _ApplyForm({required this.controller, required this.types});

  @override
  State<_ApplyForm> createState() => _ApplyFormState();
}

class _ApplyFormState extends State<_ApplyForm> {
  final _form = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String? _type;
  bool _whatsapp = true;

  @override
  void dispose() {
    for (final c in [_business, _first, _last, _email, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _personName(String? t) {
    final s = (t ?? '').trim();
    if (s.length < 2) return 'At least 2 letters.';
    return RegExp(r"^[\p{L}\s.'-]+$", unicode: true).hasMatch(s)
        ? null
        : 'Use letters only, as on your CNIC.';
  }

  void _send() {
    if (!_form.currentState!.validate()) return;
    widget.controller.apply({
      'business_name': _business.text.trim(),
      'business_type': _type,
      'contact_first_name': _first.text.trim(),
      'contact_last_name': _last.text.trim(),
      'contact_email': _email.text.trim(),
      'password': _password.text,
      'phone': LoginController.normalizePkPhone(_phone.text),
      'phone_country': 'PK',
      'wants_whatsapp_updates': _whatsapp,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tell us about your business. Hungeri checks every application '
              'before you can sign in.', style: AppText.body),
          SizedBox(height: 16.h),
          AppField(
              label: 'Business name',
              controller: _business,
              maxLength: 40,
              capitalization: TextCapitalization.words,
              validator: (t) =>
                  (t ?? '').trim().length < 2 ? 'At least 2 letters.' : null),
          Text('What kind of business is it?',
              style: AppText.small.copyWith(
                  color: const Color(MyColors.base),
                  fontWeight: FontWeight.w600)),
          SizedBox(height: 6.h),
          DropdownButtonFormField<String>(
            initialValue: _type,
            hint: const Text('Choose one'),
            items: [
              for (final (value, label) in widget.types)
                DropdownMenuItem(value: value, child: Text(label)),
            ],
            onChanged: (v) => _type = v,
            validator: (v) => v == null ? 'Choose one.' : null,
          ),
          SizedBox(height: 14.h),
          AppField(
              label: 'Your first name',
              controller: _first,
              maxLength: 40,
              capitalization: TextCapitalization.words,
              validator: _personName),
          AppField(
              label: 'Your last name',
              controller: _last,
              maxLength: 40,
              capitalization: TextCapitalization.words,
              validator: _personName),
          AppField(
              label: 'Mobile number',
              controller: _phone,
              hint: '0300 1234567',
              helper: 'You will sign in with this number.',
              keyboard: TextInputType.phone,
              maxLength: 16,
              formatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              ],
              validator: (t) =>
                  LoginController.normalizePkPhone((t ?? '').trim()) == null
                      ? 'Enter a mobile number, like 0300 1234567.'
                      : null),
          AppField(
              label: 'Email',
              controller: _email,
              keyboard: TextInputType.emailAddress,
              maxLength: 80,
              validator: emailRule),
          AppField(
              label: 'Choose a password',
              controller: _password,
              obscure: true,
              maxLength: 72,
              helper: 'At least 8 characters.',
              validator: passwordRule),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _whatsapp,
            onChanged: (v) => setState(() => _whatsapp = v ?? false),
            title: Text('Send me updates on WhatsApp', style: AppText.small),
          ),
          SizedBox(height: 12.h),
          Obx(() => PrimaryButton(
              label: 'Send application',
              busy: widget.controller.isSaving.value,
              onPressed: _send)),
        ],
      ),
    );
  }
}
