import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/ticket_category_model.dart';

class TicketCategoryRepository {
  final DatabaseHelper _dbHelper;

  TicketCategoryRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<TicketCategoryModel>> getCategoriesForEvent(String eventId) async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'ticket_categories',
      where: 'event_id = ? AND is_deleted = 0',
      whereArgs: [eventId],
      orderBy: 'price ASC',
    );
    return result.map((map) => TicketCategoryModel.fromMap(map)).toList();
  }

  Future<TicketCategoryModel?> getCategoryById(String id) async {
    final db = await _dbHelper.database;
    final result = await db.query(
      'ticket_categories',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
    if (result.isEmpty) return null;
    return TicketCategoryModel.fromMap(result.first);
  }

  Future<int> getSoldCountForCategory(String categoryId, {DatabaseExecutor? executor}) async {
    final db = executor ?? await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as sold_count FROM tickets WHERE category_id = ?',
      [categoryId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> createCategory(TicketCategoryModel category) async {
    final db = await _dbHelper.database;
    await db.insert(
      'ticket_categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
  }

  Future<void> updateCategory(TicketCategoryModel category) async {
    final db = await _dbHelper.database;
    // First, update quota atomically using the DatabaseHelper quota validation rule
    await _dbHelper.updateCategoryQuota(category.id, category.quota, executor: db);

    // Second, update remaining details (name, price)
    await db.update(
      'ticket_categories',
      {
        'name': category.name,
        'price': category.price,
      },
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  /// Performs soft delete on a ticket category (sets is_deleted = 1).
  Future<void> softDeleteCategory(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'ticket_categories',
      {'is_deleted': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
