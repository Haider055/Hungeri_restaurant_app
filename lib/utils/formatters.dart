import 'package:intl/intl.dart';

/// Plain, as the API sends it: no thousands separator, at least one
/// decimal (1070 -> "1070.0", 143.94 -> "143.94"), as the user asked.
final NumberFormat _amount = NumberFormat('0.0#', 'en_US');

String currencySymbol(String code) => switch (code.toUpperCase()) {
      'PKR' || '' => 'Rs',
      _ => code.toUpperCase(),
    };

/// Rupees: 1070 -> "1070.0".
String formatAmount(num rupees) => _amount.format(rupees);

/// "Rs 1070.0"
String money(num rupees, [String currency = 'PKR']) =>
    '${currencySymbol(currency)} ${formatAmount(rupees)}';

/// Money that can be below zero, such as a payout: "- Rs 250.0".
String signedMoney(num rupees, [String currency = 'PKR']) =>
    '${rupees < 0 ? '- ' : ''}${money(rupees.abs(), currency)}';

/// Percentage points as the API sends them: 15 -> "15%", 7.5 -> "7.5%".
String percent(num points) =>
    '${points == points.roundToDouble() ? points.toInt() : points}%';

/// API money is rupees, as a decimal ("One order, as all three apps receive
/// it", 21 Nov 2026; responses carry `x-money-units: major`). JSON drops a
/// trailing .0, so Rs 1,560 arrives as 1560 and a percentage discount can be
/// 143.94. Never send `X-Money-Units: minor`, or every amount turns back
/// into paisa. Percentages (commission_rate, tax_percent) are not money and
/// must not go through here.
double? parseMoney(dynamic rupees) {
  final v = rupees is num
      ? rupees
      : rupees is String
          ? num.tryParse(rupees.trim())
          : null;
  return v?.toDouble();
}

String timeAgo(DateTime dt, [DateTime? now]) {
  final diff = (now ?? DateTime.now()).difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
}

/// "Due in 12 min" / "Late by 4 min" relative to the promised time.
String dueLabel(DateTime promisedAt, [DateTime? now]) {
  final mins = promisedAt.difference(now ?? DateTime.now()).inMinutes;
  if (mins >= 0) return 'Due in $mins min';
  return 'Late by ${-mins} min';
}

/// "Thu 8 Oct, 19:30", how the Operations API asks scheduled orders shown.
String scheduleLabel(DateTime at) => DateFormat('EEE d MMM, HH:mm').format(at);

String titleCase(String s) => s
    .split(RegExp(r'[_\s]+'))
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');
