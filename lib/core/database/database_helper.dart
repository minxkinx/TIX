import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../errors/exceptions.dart';

class DatabaseHelper {
  static const String _dbName = 'tix_event_tickets.db';
  static const int _dbVersion = 1;

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Injects a custom database instance (useful for unit/integration testing with sqflite_ffi)
  void setTestDatabase(Database db) {
    _database = db;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _dbName);
    return await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: configure,
      onCreate: (db, version) async {
        await createSchema(db);
      },
    );
  }

  /// Enables SQLite Foreign Key Enforcement
  static Future<void> configure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON;');
  }

  /// Shared schema creation logic used by both the app and unit tests
  static Future<void> createSchema(Database db) async {
    // 1. Events Table
    await db.execute('''
      CREATE TABLE events (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        event_date TEXT NOT NULL,
        early_bird_deadline TEXT NOT NULL,
        description TEXT,
        location TEXT,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      );
    ''');

    // 2. Ticket Categories Table
    await db.execute('''
      CREATE TABLE ticket_categories (
        id TEXT PRIMARY KEY,
        event_id TEXT NOT NULL,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        quota INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE RESTRICT,
        CONSTRAINT uq_category_event UNIQUE (id, event_id)
      );
    ''');

    // 3. Transactions Table
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        event_id TEXT NOT NULL,
        category_id TEXT NOT NULL,
        buyer_name TEXT NOT NULL,
        buyer_phone TEXT NOT NULL,
        event_name_snapshot TEXT NOT NULL,
        category_name_snapshot TEXT NOT NULL,
        unit_price INTEGER NOT NULL,
        ticket_count INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        discount_amount INTEGER NOT NULL,
        total_price INTEGER NOT NULL,
        is_early_bird INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id, event_id) REFERENCES ticket_categories (id, event_id) ON DELETE RESTRICT,
        CONSTRAINT uq_transaction_composite UNIQUE (id, event_id, category_id)
      );
    ''');

    // 4. Tickets Table
    await db.execute('''
      CREATE TABLE tickets (
        id TEXT PRIMARY KEY,
        transaction_id TEXT NOT NULL,
        event_id TEXT NOT NULL,
        category_id TEXT NOT NULL,
        ticket_code TEXT UNIQUE NOT NULL,
        buyer_name TEXT NOT NULL,
        buyer_phone TEXT NOT NULL,
        event_name_snapshot TEXT NOT NULL,
        category_name_snapshot TEXT NOT NULL,
        is_checked_in INTEGER NOT NULL DEFAULT 0,
        checked_in_at TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (transaction_id, event_id, category_id) 
          REFERENCES transactions (id, event_id, category_id) ON DELETE RESTRICT
      );
    ''');

    // Non-Unique Indexes for fast querying
    await db.execute('CREATE INDEX idx_tickets_phone_event ON tickets(buyer_phone, event_id);');
    await db.execute('CREATE INDEX idx_transactions_phone_event ON transactions(buyer_phone, event_id);');
    await db.execute('CREATE INDEX idx_categories_event ON ticket_categories(event_id);');
    await db.execute('CREATE INDEX idx_tickets_transaction ON tickets(transaction_id);');
  }

  /// Atomic quota update operation with strict validation
  Future<void> updateCategoryQuota(String categoryId, int newQuota, {DatabaseExecutor? executor}) async {
    // 1. Validation: Quota cannot be negative
    if (newQuota < 0) {
      throw QuotaValidationException("Gagal mengubah kuota! Kuota tidak boleh bernilai negatif.");
    }

    final db = executor ?? await database;

    Future<void> performUpdate(DatabaseExecutor txn) async {
      // 2. Verify category exists and is active (not soft-deleted)
      final categoryMaps = await txn.query(
        'ticket_categories',
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [categoryId],
      );
      if (categoryMaps.isEmpty) {
        throw QuotaValidationException("Kategori tiket tidak ditemukan atau telah dihapus.");
      }

      // 3. Count total sold tickets for this category
      final soldResult = await txn.rawQuery(
        'SELECT COUNT(*) as sold_count FROM tickets WHERE category_id = ?',
        [categoryId],
      );
      final soldCount = Sqflite.firstIntValue(soldResult) ?? 0;

      // 4. Validation: New quota cannot be less than sold count
      if (newQuota < soldCount) {
        throw QuotaValidationException(
          "Gagal mengubah kuota! Kuota baru ($newQuota tiket) tidak boleh lebih kecil dari jumlah tiket yang sudah terjual ($soldCount tiket).",
        );
      }

      // 5. Update quota atomically
      await txn.update(
        'ticket_categories',
        {'quota': newQuota},
        where: 'id = ?',
        whereArgs: [categoryId],
      );
    }

    // Always execute inside a SQLite transaction if non-transactional db reference is passed
    if (db is Database) {
      await db.transaction((txn) async {
        await performUpdate(txn);
      });
    } else {
      await performUpdate(db);
    }
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
