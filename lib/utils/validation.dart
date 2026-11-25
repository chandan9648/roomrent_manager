import 'rent_schedule.dart';

class InputValidation {
  static String? whatsappPhone(String? value) =>
      normalizeWhatsAppPhone(value ?? '') == null
          ? 'Enter 10 Indian digits or a number with +country code.'
          : null;
  static String? requiredText(String? value, {int max = 120}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'This field is required.';
    if (text.length > max) return 'Use $max characters or fewer.';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? phone(String? value) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\+?[0-9][0-9 ()-]{6,23}$').hasMatch(text) ||
        text.replaceAll(RegExp(r'\D'), '').length < 7 ||
        text.replaceAll(RegExp(r'\D'), '').length > 15) {
      return 'Enter a valid phone number (7–15 digits).';
    }
    return null;
  }

  static String? integer(String? value,
      {int min = 1, int max = 100000000, bool optional = false}) {
    if (optional && (value?.trim().isEmpty ?? true)) return null;
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number < min || number > max) {
      return 'Enter a whole number from $min to $max.';
    }
    return null;
  }

  static String? note(String? value) => (value?.trim().length ?? 0) > 1000
      ? 'Use 1000 characters or fewer.'
      : null;
}
