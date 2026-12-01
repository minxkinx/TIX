class EventModel {
  final String id;
  final String name;
  final DateTime eventDate;
  final DateTime earlyBirdDeadline;
  final String? description;
  final String? location;
  final bool isDeleted;
  final DateTime createdAt;

  EventModel({
    required this.id,
    required this.name,
    required this.eventDate,
    required this.earlyBirdDeadline,
    this.description,
    this.location,
    this.isDeleted = false,
    required this.createdAt,
  });

  /// Evaluates whether a transaction date falls on or before the Early Bird deadline day (inclusive, until 23:59:59.999).
  bool isEarlyBirdEligible(DateTime transactionDate) {
    final endOfDeadlineDay = DateTime(
      earlyBirdDeadline.year,
      earlyBirdDeadline.month,
      earlyBirdDeadline.day,
      23,
      59,
      59,
      999,
    );
    return !transactionDate.isAfter(endOfDeadlineDay);
  }

  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'] as String,
      name: map['name'] as String,
      eventDate: DateTime.parse(map['event_date'] as String),
      earlyBirdDeadline: DateTime.parse(map['early_bird_deadline'] as String),
      description: map['description'] as String?,
      location: map['location'] as String?,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'event_date': eventDate.toIso8601String().split('T').first,
      'early_bird_deadline': earlyBirdDeadline.toIso8601String().split('T').first,
      'description': description,
      'location': location,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  EventModel copyWith({
    String? id,
    String? name,
    DateTime? eventDate,
    DateTime? earlyBirdDeadline,
    String? description,
    String? location,
    bool? isDeleted,
    DateTime? createdAt,
  }) {
    return EventModel(
      id: id ?? this.id,
      name: name ?? this.name,
      eventDate: eventDate ?? this.eventDate,
      earlyBirdDeadline: earlyBirdDeadline ?? this.earlyBirdDeadline,
      description: description ?? this.description,
      location: location ?? this.location,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
