class TicketCategoryModel {
  final String id;
  final String eventId;
  final String name;
  final int price;
  final int quota;
  final bool isDeleted;
  final DateTime createdAt;

  TicketCategoryModel({
    required this.id,
    required this.eventId,
    required this.name,
    required this.price,
    required this.quota,
    this.isDeleted = false,
    required this.createdAt,
  });

  factory TicketCategoryModel.fromMap(Map<String, dynamic> map) {
    return TicketCategoryModel(
      id: map['id'] as String,
      eventId: map['event_id'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toInt(),
      quota: (map['quota'] as num).toInt(),
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'event_id': eventId,
      'name': name,
      'price': price,
      'quota': quota,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  TicketCategoryModel copyWith({
    String? id,
    String? eventId,
    String? name,
    int? price,
    int? quota,
    bool? isDeleted,
    DateTime? createdAt,
  }) {
    return TicketCategoryModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      name: name ?? this.name,
      price: price ?? this.price,
      quota: quota ?? this.quota,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
