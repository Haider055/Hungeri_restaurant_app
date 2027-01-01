import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/sign_up_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../widgets/common.dart';

/// Email first, then the code that arrives with a new password.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final controller = Get.find<ForgotPasswordController>();
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    controller.sentTo.value == null
        ? controller.sendCode(_email.text.trim())
        : controller.reset(_code.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Forgotten password'),
      body: Form(
        key: _form,
        child: Obx(() {
          final sentTo = controller.sentTo.value;
          return ListView(
            padding: screenPadding,
            children: [
              if (sentTo == null) ...[
                Text('Enter the email on your account and we’ll send you a '
                    'code.', style: AppText.body),
                SizedBox(height: 16.h),
                AppField(
                    key: const ValueKey('email'),
                    label: 'Email',
                    controller: _email,
                    keyboard: TextInputType.emailAddress,
                    validator: emailRule),
              ] else ...[
                Text(
                    'If an account uses $sentTo, a 6-digit code is on its way. '
                    'Check your spam folder too.',
                    style: AppText.body),
                SizedBox(height: 16.h),
                AppField(
                    key: const ValueKey('code'),
                    label: 'Code from the email',
                    controller: _code,
                    keyboard: TextInputType.number,
                    maxLength: 6,
                    formatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (t) => (t ?? '').length == 6
                        ? null
                        : 'The code has 6 digits.'),
                AppField(
                    key: const ValueKey('password'),
                    label: 'New password',
                    controller: _password,
                    obscure: true,
                    maxLength: 72,
                    helper: 'At least 8 characters.',
                    validator: passwordRule),
              ],
              PrimaryButton(
                  label: sentTo == null ? 'Send the code' : 'Change password',
                  busy: controller.isSaving.value,
                  onPressed: _next),
              if (sentTo != null)
                TextButton(
                  onPressed: () {
                    _code.clear();
                    controller.sentTo.value = null;
                  },
                  child: const Text('Use another email or send it again'),
                ),
            ],
          );
        }),
      ),
    );
  }
}
