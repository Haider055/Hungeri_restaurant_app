import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/team_controller.dart';
import '../models/team_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../widgets/common.dart';

class TeamScreen extends GetView<TeamController> {
  const TeamScreen({super.key});

  void _sheet(Widget child) => Get.bottomSheet(
        child,
        backgroundColor: const Color(MyColors.surface),
        isScrollControlled: true,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(MyColors.scaffold),
      appBar: plainAppBar('Team', actions: [
        Obx(() => TextButton(
              onPressed: controller.data.value == null
                  ? null
                  : () => _sheet(_InviteSheet(
                      controller: controller,
                      roles: controller.data.value!.roles)),
              child: const Text('Invite'),
            )),
      ]),
      body: LoadView<Team>(
        controller: controller,
        builder: (team) => [
          for (final m in team.members) ...[
            SectionCard(
              // The server refuses changes to your own role or access.
              onTap: m.isYou ? null : () => _sheet(_member(m, team)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.isYou ? '${m.name} (you)' : m.name,
                            style: AppText.bodyMid),
                        if (m.email != m.name)
                          Text(m.email, style: AppText.small),
                        if (!m.canSignIn)
                          Text('Can’t sign in yet: no password set',
                              style: AppText.caption.copyWith(
                                  color: const Color(MyColors.error))),
                      ],
                    ),
                  ),
                  Tag(m.roleLabel, const Color(MyColors.accepted)),
                ],
              ),
            ),
            SizedBox(height: 12.h),
          ],
        ],
      ),
    );
  }

  Widget _member(TeamMember m, Team team) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.name, style: AppText.h3),
              _RolePicker(
                roles: team.roles,
                selected: m.role,
                onSelected: (role) {
                  closeTop();
                  controller.setRole(m, role);
                },
              ),
              TextButton.icon(
                icon: const Icon(Icons.person_remove_outlined, size: 18),
                label: const Text('Remove from this outlet'),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(MyColors.error)),
                onPressed: () async {
                  closeTop();
                  if (await confirm(
                      title: 'Remove ${m.name}?',
                      message: 'They lose access to this outlet straight away.',
                      action: 'Remove')) {
                    await controller.remove(m);
                  }
                },
              ),
            ],
          ),
        ),
      );
}

class _RolePicker extends StatelessWidget {
  final List<(String, String)> roles;
  final String selected;
  final ValueChanged<String> onSelected;
  const _RolePicker(
      {required this.roles, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) => RadioGroup<String>(
        groupValue: selected,
        onChanged: (v) => v == null ? null : onSelected(v),
        child: Column(
          children: [
            for (final (value, label) in roles)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: value,
                title: Text(label, style: AppText.bodyMid),
                subtitle: Text(Team.roleHint(value), style: AppText.caption),
              ),
          ],
        ),
      );
}

class _InviteSheet extends StatefulWidget {
  final TeamController controller;
  final List<(String, String)> roles;
  const _InviteSheet({required this.controller, required this.roles});

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();

  /// The least access, unless raised on purpose.
  late String _role = widget.roles.any((r) => r.$1 == 'staff')
      ? 'staff'
      : widget.roles.last.$1;

  @override
  void dispose() {
    _email.dispose();
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  void _send() {
    if (!_form.currentState!.validate()) return;
    String? text(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    widget.controller.invite({
      'email': _email.text.trim(),
      'role': _role,
      'first_name': text(_first),
      'last_name': text(_last),
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            16.w, 20.h, 16.w, 16.h + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Invite someone', style: AppText.h3),
              SizedBox(height: 12.h),
              AppField(
                  label: 'Email',
                  controller: _email,
                  keyboard: TextInputType.emailAddress,
                  maxLength: 255,
                  validator: emailRule),
              AppField(
                  label: 'First name (optional)',
                  controller: _first,
                  maxLength: 60,
                  capitalization: TextCapitalization.words),
              AppField(
                  label: 'Last name (optional)',
                  controller: _last,
                  maxLength: 60,
                  capitalization: TextCapitalization.words),
              _RolePicker(
                  roles: widget.roles,
                  selected: _role,
                  onSelected: (r) => setState(() => _role = r)),
              SizedBox(height: 12.h),
              Obx(() => PrimaryButton(
                  label: 'Invite',
                  busy: widget.controller.isSaving.value,
                  onPressed: _send)),
            ],
          ),
        ),
      ),
    );
  }
}
