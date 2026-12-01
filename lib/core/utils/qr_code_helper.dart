class QrCodeHelper {
  /// Generates the deterministic QR payload string from a unique ticket code.
  /// Throws [ArgumentError] if the ticket code is empty or whitespace-only.
  static String generatePayload(String ticketCode) {
    final normalized = ticketCode.trim();
    if (normalized.isEmpty) {
      throw ArgumentError('Kode tiket tidak boleh kosong untuk membuat QR Code.');
    }
    return normalized;
  }

  /// Normalizes a raw scanned QR value or manual input into a clean uppercase ticket code.
  static String normalizeScannedCode(String? rawValue) {
    if (rawValue == null) return '';
    return rawValue.trim().toUpperCase();
  }

  /// Validates whether a string is a non-empty ticket code candidate.
  static bool isValidTicketCode(String? code) {
    return normalizeScannedCode(code).isNotEmpty;
  }
}
