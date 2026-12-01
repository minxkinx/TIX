class PhoneFormatter {
  /// Normalizes a phone number to standard Indonesian format (08XXXXXXXXX).
  /// Strips spaces, dashes, dots, and transforms +62 or 62 prefix to 08.
  static String normalize(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.startsWith('+62')) {
      cleaned = '0${cleaned.substring(3)}';
    } else if (cleaned.startsWith('62')) {
      cleaned = '0${cleaned.substring(2)}';
    }
    return cleaned;
  }
}
