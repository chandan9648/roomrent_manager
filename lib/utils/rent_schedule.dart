import 'package:intl/intl.dart';

String dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

DateTime? parseDateKey(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return null;
  final date = DateTime.tryParse(value);
  return date != null && dateKey(date) == value ? date : null;
}

DateTime anniversaryInMonth(DateTime joined, DateTime month) => DateTime(
    month.year,
    month.month,
    joined.day.clamp(1, DateTime(month.year, month.month + 1, 0).day));

DateTime firstRentDue(DateTime joined) =>
    anniversaryInMonth(joined, DateTime(joined.year, joined.month + 1));

String? normalizeWhatsAppPhone(String value) {
  final cleaned = value.trim().replaceAll(RegExp(r'[ ()-]'), '');
  final candidate = cleaned.startsWith('+')
      ? cleaned
      : RegExp(r'^\d{10}$').hasMatch(cleaned)
          ? '+91$cleaned'
          : RegExp(r'^91\d{10}$').hasMatch(cleaned)
              ? '+$cleaned'
              : '';
  return RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(candidate) ? candidate : null;
}
