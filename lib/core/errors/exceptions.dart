class QuotaValidationException implements Exception {
  final String message;
  QuotaValidationException(this.message);

  @override
  String toString() => message;
}

class PurchaseLimitException implements Exception {
  final String message;
  PurchaseLimitException(this.message);

  @override
  String toString() => message;
}

class EventNotFoundException implements Exception {
  final String message;
  EventNotFoundException(this.message);

  @override
  String toString() => message;
}
