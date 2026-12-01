class TicketModel {
  final String id;
  final String transactionId;
  final String eventId;
  final String categoryId;
  final String ticketCode;
  final String buyerName;
  final String buyerPhone;
  final String eventNameSnapshot;
  final String categoryNameSnapshot;
  final bool isCheckedIn;
  final DateTime? checkedInAt;
  final DateTime createdAt;

  TicketModel({
    required this.id,
    required this.transactionId,
    required this.eventId,
    required this.categoryId,
    required this.ticketCode,
    required this.buyerName,
    required this.buyerPhone,
    required this.eventNameSnapshot,
    required this.categoryNameSnapshot,
    this.isCheckedIn = false,
    this.checkedInAt,
    required this.createdAt,
  });

  factory TicketModel.fromMap(Map<String, dynamic> map) {
    return TicketModel(
      id: map['id'] as String,
      transactionId: map['transaction_id'] as String,
      eventId: map['event_id'] as String,
      categoryId: map['category_id'] as String,
      ticketCode: map['ticket_code'] as String,
      buyerName: map['buyer_name'] as String,
      buyerPhone: map['buyer_phone'] as String,
      eventNameSnapshot: map['event_name_snapshot'] as String,
      categoryNameSnapshot: map['category_name_snapshot'] as String,
      isCheckedIn: (map['is_checked_in'] as int? ?? 0) == 1,
      checkedInAt: map['checked_in_at'] != null ? DateTime.parse(map['checked_in_at'] as String) : null,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'event_id': eventId,
      'category_id': categoryId,
      'ticket_code': ticketCode,
      'buyer_name': buyerName,
      'buyer_phone': buyerPhone,
      'event_name_snapshot': eventNameSnapshot,
      'category_name_snapshot': categoryNameSnapshot,
      'is_checked_in': isCheckedIn ? 1 : 0,
      'checked_in_at': checkedInAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  TicketModel copyWith({
    String? id,
    String? transactionId,
    String? eventId,
    String? categoryId,
    String? ticketCode,
    String? buyerName,
    String? buyerPhone,
    String? eventNameSnapshot,
    String? categoryNameSnapshot,
    bool? isCheckedIn,
    DateTime? checkedInAt,
    DateTime? createdAt,
  }) {
    return TicketModel(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      eventId: eventId ?? this.eventId,
      categoryId: categoryId ?? this.categoryId,
      ticketCode: ticketCode ?? this.ticketCode,
      buyerName: buyerName ?? this.buyerName,
      buyerPhone: buyerPhone ?? this.buyerPhone,
      eventNameSnapshot: eventNameSnapshot ?? this.eventNameSnapshot,
      categoryNameSnapshot: categoryNameSnapshot ?? this.categoryNameSnapshot,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
