const _monthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _monthsFull = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String formatDay(DateTime date) =>
    '${_monthsShort[date.month - 1]} ${date.day}, ${date.year}';

String formatMonth(DateTime date) => '${_monthsFull[date.month - 1]} ${date.year}';

String formatMonthShort(DateTime date) => _monthsShort[date.month - 1];

String formatMoney(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return negative ? '-$buffer' : buffer.toString();
}

String formatPercent(int? percent) {
  if (percent == null) return '';
  if (percent > 0) return '+$percent%';
  return '$percent%';
}

String dateToJson(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

DateTime dateFromJson(String value) {
  final parts = value.split('-');
  if (parts.length != 3) return dateOnly(DateTime.now());
  final year = int.tryParse(parts[0]) ?? 2026;
  final month = int.tryParse(parts[1]) ?? 1;
  final day = int.tryParse(parts[2]) ?? 1;
  return DateTime(year, month, day);
}

DateTime addMonths(DateTime date, int months) {
  final target = DateTime(date.year, date.month + months, 1);
  final lastDay = DateTime(target.year, target.month + 1, 0).day;
  final day = date.day <= lastDay ? date.day : lastDay;
  return DateTime(target.year, target.month, day);
}

DateTime nextMonthlyDate(DateTime dayOfMonth, DateTime today) {
  final start = dateOnly(today);
  var due = DateTime(start.year, start.month, 1);
  final last = DateTime(due.year, due.month + 1, 0).day;
  final day = dayOfMonth.day <= last ? dayOfMonth.day : last;
  due = DateTime(due.year, due.month, day);
  if (due.isBefore(start)) due = addMonths(due, 1);
  return due;
}

String initialOf(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'M';
  return trimmed[0].toUpperCase();
}

int asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool asBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  return fallback;
}

String asString(dynamic value, [String fallback = '']) {
  if (value is String) return value;
  return fallback;
}
