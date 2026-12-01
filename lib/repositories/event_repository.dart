import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/event_model.dart';

class EventRepository {
  final DatabaseHelper _dbHelper;

  EventRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<EventModel>> getAllEvents() async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'events',
      where: 'is_deleted = 0',
      orderBy: 'event_date ASC',
    );
    return result.map((map) => EventModel.fromMap(map)).toList();
  }

  Future<EventModel?> getEventById(String id) async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'events',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
    if (result.isEmpty) return null;
    return EventModel.fromMap(result.first);
  }

  Future<void> createEvent(EventModel event) async {
    final db = await _dbHelper.database;
    await db.insert(
      'events',
      event.toMap(),
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
  }

  Future<void> updateEvent(EventModel event) async {
    final db = await _dbHelper.database;
    await db.update(
      'events',
      event.toMap(),
      where: 'id = ?',
      whereArgs: [event.id],
    );
  }

  /// Performs soft delete on an event (sets is_deleted = 1).
  /// Preserves connected transactions and tickets for historical sales reports.
  Future<void> softDeleteEvent(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'events',
      {'is_deleted': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
