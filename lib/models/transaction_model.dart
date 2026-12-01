class TransactionModel {
  final String id;
  final String eventId;
  final String categoryId;
  final String buyerName;
  final String buyerPhone;
  final String eventNameSnapshot;
  final String categoryNameSnapshot;
  final int unitPrice;
  final int ticketCount;
  final int subtotal;
  final int discountAmount;
  final int totalPrice;
  final bool isEarlyBird;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.eventId,
    required this.categoryId,
    required this.buyerName,
    required this.buyerPhone,
    required this.eventNameSnapshot,
    required this.categoryNameSnapshot,
    required this.unitPrice,
    required this.ticketCount,
    required this.subtotal,
    required this.discountAmount,
    required this.totalPrice,
    required this.isEarlyBird,
    required this.createdAt,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      eventId: map['event_id'] as String,
      categoryId: map['category_id'] as String,
      buyerName: map['buyer_name'] as String,
      buyerPhone: map['buyer_phone'] as String,
      eventNameSnapshot: map['event_name_snapshot'] as String,
      categoryNameSnapshot: map['category_name_snapshot'] as String,
      unitPrice: (map['unit_price'] as num).toInt(),
      ticketCount: (map['ticket_count'] as num).toInt(),
      subtotal: (map['subtotal'] as num).toInt(),
      discountAmount: (map['discount_amount'] as num).toInt(),
      totalPrice: (map['total_price'] as num).toInt(),
      isEarlyBird: (map['is_early_bird'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'event_id': eventId,
      'category_id': categoryId,
      'buyer_name': buyerName,
      'buyer_phone': buyerPhone,
      'event_name_snapshot': eventNameSnapshot,
      'category_name_snapshot': categoryNameSnapshot,
      'unit_price': unitPrice,
      'ticket_count': ticketCount,
      'subtotal': subtotal,
      'discount_amount': discountAmount,
      'total_price': totalPrice,
      'is_early_bird': isEarlyBird ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
