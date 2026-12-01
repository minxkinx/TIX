import 'dart:math';

class TicketCodeGenerator {
  static final Random _random = Random();
  static const String _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Avoid ambiguous chars O, 0, I, 1

  /// Generates a random candidate ticket code in format: TIX-[EVT_ID_SHORT]-[CAT_ID_SHORT]-[6_ALPHANUM]
  static String generateCandidate({
    required String eventId,
    required String categoryId,
  }) {
    final evtShort = eventId.length > 4 ? eventId.substring(0, 4).toUpperCase() : eventId.toUpperCase();
    final catShort = categoryId.length > 4 ? categoryId.substring(0, 4).toUpperCase() : categoryId.toUpperCase();

    final randomSuffix = StringBuffer();
    for (int i = 0; i < 6; i++) {
      randomSuffix.write(_chars[_random.nextInt(_chars.length)]);
    }

    return 'TIX-$evtShort-$catShort-$randomSuffix';
  }
}
