import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controllers/load_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

/// The plain app bar every inner screen has.
AppBar plainAppBar(String title,
        {List<Widget>? actions, PreferredSizeWidget? bottom}) =>
    AppBar(
      backgroundColor: const Color(MyColors.scaffold),
      elevation: 0,
      title: Text(title, style: AppText.h3),
      iconTheme: const IconThemeData(color: Color(MyColors.base)),
      actions: actions,
      bottom: bottom,
    );

/// Closes the sheet, dialog or screen on top. Get.back() doesn't while a
/// snackbar shows: it closes the snackbar instead, and the tap is lost.
void closeTop<T>([T? result]) => Get.key.currentState?.pop<T>(result);

/// White rounded card, with an optional heading.
class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final VoidCallback? onTap;
  const SectionCard({super.key, this.title, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(MyColors.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: const BorderSide(color: Color(MyColors.border)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(title!, style: AppText.h3),
                SizedBox(height: 12.h),
              ],
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// "Label ........ value"
class ValueRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  const ValueRow(this.label, this.value,
      {super.key, this.bold = false, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              child: Text(label,
                  style: bold ? AppText.bodyMid : AppText.small)),
          SizedBox(width: 12.w),
          Text(
            value,
            textAlign: TextAlign.end,
            style: (bold
                    ? AppText.bodyMid.copyWith(fontWeight: FontWeight.w700)
                    : AppText.small.copyWith(color: const Color(MyColors.base)))
                .copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

/// A coloured line of advice.
class Hint extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  const Hint(
    this.text, {
    super.key,
    this.color = const Color(MyColors.accepted),
    this.icon = Icons.info_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16.sp, color: color),
          SizedBox(width: 8.w),
          Expanded(
              child: Text(text,
                  style: AppText.small
                      .copyWith(color: const Color(MyColors.base)))),
        ],
      ),
    );
  }
}

/// Empty and error states. Scrollable, so pull-to-refresh works on them too.
class CentredMessage extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onRetry;
  const CentredMessage(
      {super.key, required this.icon, required this.label, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Container(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48.sp, color: const Color(MyColors.grey500)),
              SizedBox(height: 14.h),
              Text(label, style: AppText.bodyMid, textAlign: TextAlign.center),
              if (onRetry != null) ...[
                SizedBox(height: 8.h),
                TextButton(onPressed: onRetry, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _spinner =
    Center(child: CircularProgressIndicator(color: Color(MyColors.primary)));

EdgeInsets get screenPadding => EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h);

/// Spinner, error with retry, or [builder], with pull-to-refresh.
class LoadView<T> extends StatelessWidget {
  final LoadController<T> controller;
  final List<Widget> Function(T data) builder;
  const LoadView({super.key, required this.controller, required this.builder});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final data = controller.data.value;
      final error = controller.error.value;
      if (data == null) {
        if (controller.isLoading.value) return _spinner;
        return CentredMessage(
            icon: Icons.cloud_off_rounded,
            label: error.isEmpty ? 'Nothing to show.' : error,
            onRetry: controller.load);
      }
      return RefreshIndicator(
        color: const Color(MyColors.primary),
        onRefresh: controller.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: screenPadding,
          children: [
            if (error.isNotEmpty) ...[
              Hint('Could not refresh: $error',
                  color: const Color(MyColors.error)),
              SizedBox(height: 12.h),
            ],
            ...builder(data),
          ],
        ),
      );
    });
  }
}

/// A list that loads its next page as the end comes near.
class PagedView<T> extends StatelessWidget {
  final PagedController<T> controller;
  final Widget Function(T item) itemBuilder;
  final IconData emptyIcon;
  final String emptyLabel;
  final List<Widget> Function()? header;
  const PagedView({
    super.key,
    required this.controller,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.emptyLabel,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.items.toList();
      final loading = controller.isLoading.value;
      final error = controller.error.value;
      final more = controller.hasMore.value;
      final head = header?.call() ?? const <Widget>[];

      if (items.isEmpty && head.isEmpty) {
        if (loading) return _spinner;
        return RefreshIndicator(
          color: const Color(MyColors.primary),
          onRefresh: controller.load,
          child: error.isNotEmpty
              ? CentredMessage(
                  icon: Icons.cloud_off_rounded,
                  label: error,
                  onRetry: controller.load)
              : CentredMessage(icon: emptyIcon, label: emptyLabel),
        );
      }

      final tail = <Widget>[
        if (items.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 48.h),
            child: loading
                ? _spinner
                : Text(error.isNotEmpty ? error : emptyLabel,
                    style: AppText.bodyMid, textAlign: TextAlign.center),
          ),
        if (more)
          Padding(padding: EdgeInsets.all(12.r), child: _spinner),
      ];

      return NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 300) controller.loadMore();
          return false;
        },
        child: RefreshIndicator(
          color: const Color(MyColors.primary),
          onRefresh: controller.load,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: screenPadding,
            itemCount: head.length + items.length + tail.length,
            separatorBuilder: (_, __) => SizedBox(height: 12.h),
            itemBuilder: (_, i) {
              if (i < head.length) return head[i];
              i -= head.length;
              if (i < items.length) return itemBuilder(items[i]);
              return tail[i - items.length];
            },
          ),
        ),
      );
    });
  }
}

/// A row of single-choice chips that scrolls sideways.
class ChoiceBar<V> extends StatelessWidget {
  final List<(V, String)> options;
  final V selected;
  final ValueChanged<V> onSelected;
  const ChoiceBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (value, label) in options)
            Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: ChoiceChip(
                label: Text(label),
                selected: selected == value,
                onSelected: (_) => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}

/// Full-width main button with a spinner while it works.
class PrimaryButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const PrimaryButton(
      {super.key, required this.label, this.busy = false, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: const CircularProgressIndicator(strokeWidth: 2))
            : Text(label),
      ),
    );
  }
}

/// "For how long?" Returns null when the person backs out; otherwise the
/// minutes, or null minutes for "until I switch it back on".
Future<({int? minutes})?> askHowLong({
  required String title,
  required List<(int, String)> options,
  required String openEnded,
}) =>
    Get.bottomSheet<({int? minutes})>(
      SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(8.w, 16.h, 8.w, 8.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Text(title, style: AppText.h3),
              ),
              SizedBox(height: 8.h),
              for (final (minutes, label) in options)
                ListTile(
                  leading: const Icon(Icons.timer_outlined,
                      color: Color(MyColors.primaryInk)),
                  title: Text(label, style: AppText.body),
                  onTap: () => closeTop((minutes: minutes)),
                ),
              ListTile(
                leading: const Icon(Icons.block_rounded,
                    color: Color(MyColors.error)),
                title: Text(openEnded, style: AppText.body),
                onTap: () => closeTop((minutes: null)),
              ),
            ],
          ),
        ),
      ),
      backgroundColor: const Color(MyColors.surface),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
    );

/// Yes or no, for anything that removes something.
Future<bool> confirm({
  required String title,
  required String message,
  required String action,
}) async =>
    await Get.dialog<bool>(AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => closeTop(false),
            child: const Text('Cancel')),
        TextButton(
          onPressed: () => closeTop(true),
          style: TextButton.styleFrom(
              foregroundColor: const Color(MyColors.error)),
          child: Text(action),
        ),
      ],
    )) ??
    false;

/// A small coloured label, such as a status.
class Tag extends StatelessWidget {
  final String label;
  final Color color;
  const Tag(this.label, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(label,
          style: AppText.caption.copyWith(
              color: const Color(MyColors.base), fontWeight: FontWeight.w600)),
    );
  }
}

/// A labelled form field.
class AppField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final int? maxLength;
  final int maxLines;
  final bool obscure;
  final TextCapitalization capitalization;
  final List<TextInputFormatter>? formatters;
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.keyboard,
    this.validator,
    this.maxLength,
    this.maxLines = 1,
    this.obscure = false,
    this.capitalization = TextCapitalization.none,
    this.formatters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppText.small.copyWith(
                  color: const Color(MyColors.base),
                  fontWeight: FontWeight.w600)),
          SizedBox(height: 6.h),
          TextFormField(
            controller: controller,
            keyboardType: keyboard,
            validator: validator,
            maxLength: maxLength,
            maxLines: maxLines,
            obscureText: obscure,
            textCapitalization: capitalization,
            inputFormatters: formatters,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              helperMaxLines: 3,
              errorMaxLines: 3,
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}

/// "150.50" -> 150.5, "" -> null.
double? typedNumber(TextEditingController c) =>
    double.tryParse(c.text.trim().replaceAll(',', ''));

/// A number between [min] and [max]; empty only when [optional].
String? Function(String?) numberRule(
        {double min = 0, double? max, bool optional = false}) =>
    (text) {
      final t = (text ?? '').trim();
      if (t.isEmpty) return optional ? null : 'Fill this in.';
      final v = double.tryParse(t.replaceAll(',', ''));
      if (v == null) return 'Enter a number.';
      if (v < min) return 'At least ${_short(min)}.';
      if (max != null && v > max) return 'At most ${_short(max)}.';
      return null;
    };

String _short(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

String? requiredRule(String? text) =>
    (text ?? '').trim().isEmpty ? 'Fill this in.' : null;

/// A day, then a time. Null when the person backs out of either.
Future<DateTime?> pickDateTime(BuildContext context,
    {DateTime? initial, DateTime? first}) async {
  final now = DateTime.now();
  final start = first ?? now;
  final at = initial != null && initial.isAfter(start) ? initial : start;
  final date = await showDatePicker(
    context: context,
    initialDate: at,
    firstDate: start,
    lastDate: DateTime(now.year + 3),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
      context: context, initialTime: TimeOfDay.fromDateTime(at));
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

String? emailRule(String? text) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((text ?? '').trim())
        ? null
        : 'Enter an email address.';

String? passwordRule(String? text) =>
    (text ?? '').length < 8 ? 'At least 8 characters.' : null;
