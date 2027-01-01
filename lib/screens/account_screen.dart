import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/account_controller.dart';
import '../services/session_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../widgets/common.dart';
import '../widgets/photo_picker.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final controller = Get.find<AccountController>();
  final _form = GlobalKey<FormState>();
  final _me = SessionService.instance.user;

  late final _first = TextEditingController(text: _me.value?.firstName);
  late final _last = TextEditingController(text: _me.value?.lastName);
  late final _email = TextEditingController(text: _me.value?.email);
  final _password = TextEditingController();

  bool get _emailChanged =>
      _email.text.trim().toLowerCase() !=
      (_me.value?.email ?? '').toLowerCase();

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await controller.saveProfile({
      'first_name': _first.text.trim(),
      'last_name': _last.text.trim().isEmpty ? null : _last.text.trim(),
      if (_emailChanged) ...{
        'email': _email.text.trim(),
        'current_password': _password.text,
      },
    });
    _password.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Your account'),
      body: Form(
        key: _form,
        child: ListView(
          padding: screenPadding,
          children: [
            SectionCard(
              child: Column(
                children: [
                  Obx(() => PhotoField(
                        label: _me.value?.name ?? '',
                        hint: _me.value?.phone ?? '',
                        url: _me.value?.avatarUrl,
                        aspect: 1,
                        width: 72.w,
                        busy: controller.isSaving.value,
                        onPicked: controller.uploadPhoto,
                        onRemove: controller.removePhoto,
                      )),
                  AppField(
                      label: 'First name',
                      controller: _first,
                      maxLength: 60,
                      capitalization: TextCapitalization.words,
                      validator: requiredRule),
                  AppField(
                      label: 'Last name',
                      controller: _last,
                      maxLength: 60,
                      capitalization: TextCapitalization.words),
                  AppField(
                      label: 'Email',
                      controller: _email,
                      maxLength: 255,
                      helper: 'Codes for a forgotten password go here.',
                      keyboard: TextInputType.emailAddress,
                      validator: emailRule),
                  ListenableBuilder(
                    listenable: _email,
                    builder: (_, __) => _emailChanged
                        ? AppField(
                            label: 'Your password, to change the email',
                            controller: _password,
                            obscure: true,
                            validator: requiredRule)
                        : const SizedBox.shrink(),
                  ),
                  Obx(() => PrimaryButton(
                      label: 'Save',
                      busy: controller.isSaving.value,
                      onPressed: _save)),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            SectionCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_outline_rounded),
                    title: Text('Change password', style: AppText.bodyMid),
                    onTap: () =>
                        Get.to(() => ChangePasswordScreen(controller)),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.logout_rounded,
                        color: Color(MyColors.error)),
                    title:
                        Text('Sign out everywhere', style: AppText.bodyMid),
                    subtitle: Text('This phone and every other device',
                        style: AppText.caption),
                    onTap: () async {
                      if (await confirm(
                          title: 'Sign out everywhere?',
                          message: 'New orders stop ringing on every device '
                              'until someone signs in again.',
                          action: 'Sign out')) {
                        await controller.signOutEverywhere();
                      }
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Text('To change your phone number or close your account, contact '
                'Hungeri support.', style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  final AccountController controller;
  const ChangePasswordScreen(this.controller, {super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _again = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Change password'),
      body: Form(
        key: _form,
        child: ListView(
          padding: screenPadding,
          children: [
            AppField(
                label: 'Current password',
                controller: _current,
                obscure: true,
                validator: requiredRule),
            AppField(
                label: 'New password',
                controller: _next,
                obscure: true,
                maxLength: 72,
                helper: 'At least 8 characters.',
                validator: passwordRule),
            AppField(
                label: 'New password again',
                controller: _again,
                obscure: true,
                maxLength: 72,
                validator: (t) =>
                    t == _next.text ? null : 'The two don’t match.'),
            Obx(() => PrimaryButton(
                  label: 'Change password',
                  busy: widget.controller.isSaving.value,
                  onPressed: () {
                    if (_form.currentState!.validate()) {
                      widget.controller
                          .changePassword(_current.text, _next.text);
                    }
                  },
                )),
          ],
        ),
      ),
    );
  }
}
