import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tix/core/database/database_helper.dart';
import 'package:tix/core/errors/exceptions.dart';
import 'package:tix/models/event_model.dart';
import 'package:tix/models/ticket_category_model.dart';
import 'package:tix/models/ticket_model.dart';
import 'package:tix/models/transaction_model.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;

  setUp(() async {
    db = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onConfigure: (db) async {
        await DatabaseHelper.configure(db);
      },
      onCreate: (db, version) async {
        await DatabaseHelper.createSchema(db);
      },
    );
    DatabaseHelper.instance.setTestDatabase(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('Database Schema & Foreign Key Enforcement Tests', () {
    test('PRAGMA foreign_keys is verified to be ON (1)', () async {
      final result = await db.rawQuery('PRAGMA foreign_keys;');
      expect(result.first.values.first, equals(1));
    });

    test('Inserting category with non-existent event_id MUST throw Foreign Key DatabaseException', () async {
      expect(
        () async {
          await db.insert('ticket_categories', {
            'id': 'cat_invalid',
            'event_id': 'non_existent_event_id',
            'name': 'Regular',
            'price': 500000,
            'quota': 100,
            'is_deleted': 0,
            'created_at': DateTime.now().toIso8601String(),
          });
        },
        throwsA(isA<DatabaseException>()),
      );
    });

    test('Composite Foreign Key enforces category_id MUST match its corresponding event_id in transactions', () async {
      await db.insert('events', {
        'id': 'evt_A',
        'name': 'Konser Jazz A',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('events', {
        'id': 'evt_B',
        'name': 'Fest Rock B',
        'event_date': '2026-06-20',
        'early_bird_deadline': '2026-06-01',
        'created_at': DateTime.now().toIso8601String(),
      });

      await db.insert('ticket_categories', {
        'id': 'cat_C1',
        'event_id': 'evt_A',
        'name': 'VIP Jazz',
        'price': 1200000,
        'quota': 50,
        'created_at': DateTime.now().toIso8601String(),
      });

      expect(
        () async {
          await db.insert('transactions', {
            'id': 'trx_mismatch',
            'event_id': 'evt_B', // Mismatch! cat_C1 belongs to evt_A
            'category_id': 'cat_C1',
            'buyer_name': 'Test Buyer',
            'buyer_phone': '08123456789',
            'event_name_snapshot': 'Fest Rock B',
            'category_name_snapshot': 'VIP Jazz',
            'unit_price': 1200000,
            'ticket_count': 1,
            'subtotal': 1200000,
            'discount_amount': 0,
            'total_price': 1200000,
            'is_early_bird': 0,
            'created_at': DateTime.now().toIso8601String(),
          });
        },
        throwsA(isA<DatabaseException>()),
      );
    });

    test('Composite Foreign Key enforces ticket event_id and category_id MUST match transaction', () async {
      await db.insert('events', {
        'id': 'evt_A',
        'name': 'Konser Jazz A',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('events', {
        'id': 'evt_B',
        'name': 'Fest Rock B',
        'event_date': '2026-06-20',
        'early_bird_deadline': '2026-06-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_C1',
        'event_id': 'evt_A',
        'name': 'VIP Jazz',
        'price': 1200000,
        'quota': 50,
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_C2',
        'event_id': 'evt_B',
        'name': 'Rock Regular',
        'price': 500000,
        'quota': 100,
        'created_at': DateTime.now().toIso8601String(),
      });

      await db.insert('transactions', {
        'id': 'trx_001',
        'event_id': 'evt_A',
        'category_id': 'cat_C1',
        'buyer_name': 'Budi',
        'buyer_phone': '08123456789',
        'event_name_snapshot': 'Konser Jazz A',
        'category_name_snapshot': 'VIP Jazz',
        'unit_price': 1200000,
        'ticket_count': 1,
        'subtotal': 1200000,
        'discount_amount': 0,
        'total_price': 1200000,
        'is_early_bird': 0,
        'created_at': DateTime.now().toIso8601String(),
      });

      await db.insert('tickets', {
        'id': 'tix_valid',
        'transaction_id': 'trx_001',
        'event_id': 'evt_A',
        'category_id': 'cat_C1',
        'ticket_code': 'TIX-VALID-001',
        'buyer_name': 'Budi',
        'buyer_phone': '08123456789',
        'event_name_snapshot': 'Konser Jazz A',
        'category_name_snapshot': 'VIP Jazz',
        'is_checked_in': 0,
        'checked_in_at': null,
        'created_at': DateTime.now().toIso8601String(),
      });

      final validResult = await db.query('tickets', where: 'id = ?', whereArgs: ['tix_valid']);
      expect(validResult.length, equals(1));

      expect(
        () async {
          await db.insert('tickets', {
            'id': 'tix_invalid_event',
            'transaction_id': 'trx_001',
            'event_id': 'evt_B', // Mismatch!
            'category_id': 'cat_C1',
            'ticket_code': 'TIX-INVALID-001',
            'buyer_name': 'Budi',
            'buyer_phone': '08123456789',
            'event_name_snapshot': 'Fest Rock B',
            'category_name_snapshot': 'VIP Jazz',
            'is_checked_in': 0,
            'checked_in_at': null,
            'created_at': DateTime.now().toIso8601String(),
          });
        },
        throwsA(isA<DatabaseException>()),
      );

      expect(
        () async {
          await db.insert('tickets', {
            'id': 'tix_invalid_cat',
            'transaction_id': 'trx_001',
            'event_id': 'evt_A',
            'category_id': 'cat_C2', // Mismatch!
            'ticket_code': 'TIX-INVALID-002',
            'buyer_name': 'Budi',
            'buyer_phone': '08123456789',
            'event_name_snapshot': 'Konser Jazz A',
            'category_name_snapshot': 'Rock Regular',
            'is_checked_in': 0,
            'checked_in_at': null,
            'created_at': DateTime.now().toIso8601String(),
          });
        },
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('Atomic Quota Update Tests', () {
    test('1. Quota increased successfully (50 -> 100)', () async {
      await db.insert('events', {
        'id': 'evt_1',
        'name': 'Event One',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_1',
        'event_id': 'evt_1',
        'name': 'Regular',
        'price': 100000,
        'quota': 50,
        'created_at': DateTime.now().toIso8601String(),
      });

      await DatabaseHelper.instance.updateCategoryQuota('cat_1', 100);

      final catResult = await db.query('ticket_categories', where: 'id = ?', whereArgs: ['cat_1']);
      expect(catResult.first['quota'], equals(100));
    });

    test('2. Quota decreased successfully when newQuota >= soldCount (50 -> 10 with 3 sold)', () async {
      await db.insert('events', {
        'id': 'evt_1',
        'name': 'Event One',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_1',
        'event_id': 'evt_1',
        'name': 'Regular',
        'price': 100000,
        'quota': 50,
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('transactions', {
        'id': 'trx_1',
        'event_id': 'evt_1',
        'category_id': 'cat_1',
        'buyer_name': 'Buyer A',
        'buyer_phone': '0812345678',
        'event_name_snapshot': 'Event One',
        'category_name_snapshot': 'Regular',
        'unit_price': 100000,
        'ticket_count': 3,
        'subtotal': 300000,
        'discount_amount': 0,
        'total_price': 300000,
        'is_early_bird': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
      for (int i = 1; i <= 3; i++) {
        await db.insert('tickets', {
          'id': 'tix_$i',
          'transaction_id': 'trx_1',
          'event_id': 'evt_1',
          'category_id': 'cat_1',
          'ticket_code': 'TIX-00$i',
          'buyer_name': 'Buyer A',
          'buyer_phone': '0812345678',
          'event_name_snapshot': 'Event One',
          'category_name_snapshot': 'Regular',
          'is_checked_in': 0,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      // Decrease quota to 10 (>= 3 sold)
      await DatabaseHelper.instance.updateCategoryQuota('cat_1', 10);

      final catResult = await db.query('ticket_categories', where: 'id = ?', whereArgs: ['cat_1']);
      expect(catResult.first['quota'], equals(10));
    });

    test('3. Quota rejected when newQuota < soldCount (attempting 2 with 3 sold)', () async {
      await db.insert('events', {
        'id': 'evt_1',
        'name': 'Event One',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_1',
        'event_id': 'evt_1',
        'name': 'Regular',
        'price': 100000,
        'quota': 50,
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('transactions', {
        'id': 'trx_1',
        'event_id': 'evt_1',
        'category_id': 'cat_1',
        'buyer_name': 'Buyer A',
        'buyer_phone': '0812345678',
        'event_name_snapshot': 'Event One',
        'category_name_snapshot': 'Regular',
        'unit_price': 100000,
        'ticket_count': 3,
        'subtotal': 300000,
        'discount_amount': 0,
        'total_price': 300000,
        'is_early_bird': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
      for (int i = 1; i <= 3; i++) {
        await db.insert('tickets', {
          'id': 'tix_$i',
          'transaction_id': 'trx_1',
          'event_id': 'evt_1',
          'category_id': 'cat_1',
          'ticket_code': 'TIX-00$i',
          'buyer_name': 'Buyer A',
          'buyer_phone': '0812345678',
          'event_name_snapshot': 'Event One',
          'category_name_snapshot': 'Regular',
          'is_checked_in': 0,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      expect(
        () async {
          await DatabaseHelper.instance.updateCategoryQuota('cat_1', 2);
        },
        throwsA(isA<QuotaValidationException>()),
      );

      final catResult = await db.query('ticket_categories', where: 'id = ?', whereArgs: ['cat_1']);
      expect(catResult.first['quota'], equals(50));
    });

    test('4. Negative quota rejected (-5)', () async {
      await db.insert('events', {
        'id': 'evt_1',
        'name': 'Event One',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_1',
        'event_id': 'evt_1',
        'name': 'Regular',
        'price': 100000,
        'quota': 50,
        'created_at': DateTime.now().toIso8601String(),
      });

      expect(
        () async {
          await DatabaseHelper.instance.updateCategoryQuota('cat_1', -5);
        },
        throwsA(isA<QuotaValidationException>()),
      );

      final catResult = await db.query('ticket_categories', where: 'id = ?', whereArgs: ['cat_1']);
      expect(catResult.first['quota'], equals(50));
    });

    test('5. Non-existent or soft-deleted category rejected', () async {
      await db.insert('events', {
        'id': 'evt_1',
        'name': 'Event One',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_deleted',
        'event_id': 'evt_1',
        'name': 'Deleted Category',
        'price': 100000,
        'quota': 50,
        'is_deleted': 1, // Soft-deleted
        'created_at': DateTime.now().toIso8601String(),
      });

      // Non-existent ID
      expect(
        () async {
          await DatabaseHelper.instance.updateCategoryQuota('bogus_cat_id', 100);
        },
        throwsA(isA<QuotaValidationException>()),
      );

      // Soft-deleted ID
      expect(
        () async {
          await DatabaseHelper.instance.updateCategoryQuota('cat_deleted', 100);
        },
        throwsA(isA<QuotaValidationException>()),
      );
    });

    test('6. Failed quota operation leaves quota, transactions, and tickets completely unchanged', () async {
      await db.insert('events', {
        'id': 'evt_1',
        'name': 'Event One',
        'event_date': '2026-05-10',
        'early_bird_deadline': '2026-05-01',
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('ticket_categories', {
        'id': 'cat_1',
        'event_id': 'evt_1',
        'name': 'Regular',
        'price': 100000,
        'quota': 20,
        'created_at': DateTime.now().toIso8601String(),
      });
      await db.insert('transactions', {
        'id': 'trx_1',
        'event_id': 'evt_1',
        'category_id': 'cat_1',
        'buyer_name': 'Buyer A',
        'buyer_phone': '0812345678',
        'event_name_snapshot': 'Event One',
        'category_name_snapshot': 'Regular',
        'unit_price': 100000,
        'ticket_count': 2,
        'subtotal': 200000,
        'discount_amount': 0,
        'total_price': 200000,
        'is_early_bird': 0,
        'created_at': DateTime.now().toIso8601String(),
      });

      final initialTrxCount = (await db.query('transactions')).length;
      final initialCatQuota = (await db.query('ticket_categories')).first['quota'];

      try {
        await DatabaseHelper.instance.updateCategoryQuota('cat_1', -10);
      } catch (_) {}

      final postTrxCount = (await db.query('transactions')).length;
      final postCatQuota = (await db.query('ticket_categories')).first['quota'];

      expect(postTrxCount, equals(initialTrxCount));
      expect(postCatQuota, equals(initialCatQuota));
    });
  });

  group('Comprehensive DateTime & Model Serialization Tests (fromMap / toMap)', () {
    test('EventModel serializes and deserializes all properties including DateTimes correctly', () {
      final now = DateTime.parse('2026-04-15T10:30:00.000');
      final event = EventModel(
        id: 'evt_100',
        name: 'Pesta Musik Bali',
        eventDate: DateTime.parse('2026-08-15T00:00:00.000'),
        earlyBirdDeadline: DateTime.parse('2026-08-01T00:00:00.000'),
        description: 'Festival terbesar di Bali',
        location: 'Denpasar',
        isDeleted: false,
        createdAt: now,
      );

      final map = event.toMap();
      final result = EventModel.fromMap(map);

      expect(result.id, equals(event.id));
      expect(result.name, equals(event.name));
      expect(result.eventDate, equals(event.eventDate));
      expect(result.earlyBirdDeadline, equals(event.earlyBirdDeadline));
      expect(result.description, equals(event.description));
      expect(result.location, equals(event.location));
      expect(result.isDeleted, equals(event.isDeleted));
      expect(result.createdAt, equals(event.createdAt));
    });

    test('EventModel handles null description and location properly', () {
      final now = DateTime.parse('2026-04-15T10:30:00.000');
      final event = EventModel(
        id: 'evt_null',
        name: 'Event Without Optional Fields',
        eventDate: DateTime.parse('2026-09-01T00:00:00.000'),
        earlyBirdDeadline: DateTime.parse('2026-08-20T00:00:00.000'),
        description: null,
        location: null,
        isDeleted: true,
        createdAt: now,
      );

      final map = event.toMap();
      expect(map['description'], isNull);
      expect(map['location'], isNull);

      final result = EventModel.fromMap(map);
      expect(result.description, isNull);
      expect(result.location, isNull);
      expect(result.isDeleted, isTrue);
    });

    test('TicketCategoryModel serializes and deserializes all properties including DateTime correctly', () {
      final now = DateTime.parse('2026-04-15T12:00:00.000');
      final cat = TicketCategoryModel(
        id: 'cat_VIP',
        eventId: 'evt_100',
        name: 'VIP Front Row',
        price: 1200000,
        quota: 100,
        isDeleted: false,
        createdAt: now,
      );

      final map = cat.toMap();
      final result = TicketCategoryModel.fromMap(map);

      expect(result.id, equals(cat.id));
      expect(result.eventId, equals(cat.eventId));
      expect(result.name, equals(cat.name));
      expect(result.price, equals(cat.price));
      expect(result.quota, equals(cat.quota));
      expect(result.isDeleted, equals(cat.isDeleted));
      expect(result.createdAt, equals(cat.createdAt));
    });

    test('TransactionModel serializes and deserializes all properties including DateTime correctly', () {
      final now = DateTime.parse('2026-04-15T14:45:30.000');
      final trx = TransactionModel(
        id: 'trx_999',
        eventId: 'evt_100',
        categoryId: 'cat_VIP',
        buyerName: 'I Nyoman Prema Duta',
        buyerPhone: '081234567890',
        eventNameSnapshot: 'Pesta Musik Bali',
        categoryNameSnapshot: 'VIP Front Row',
        unitPrice: 1200000,
        ticketCount: 2,
        subtotal: 2400000,
        discountAmount: 480000,
        totalPrice: 1920000,
        isEarlyBird: true,
        createdAt: now,
      );

      final map = trx.toMap();
      final result = TransactionModel.fromMap(map);

      expect(result.id, equals(trx.id));
      expect(result.eventId, equals(trx.eventId));
      expect(result.categoryId, equals(trx.categoryId));
      expect(result.buyerName, equals(trx.buyerName));
      expect(result.buyerPhone, equals(trx.buyerPhone));
      expect(result.eventNameSnapshot, equals(trx.eventNameSnapshot));
      expect(result.categoryNameSnapshot, equals(trx.categoryNameSnapshot));
      expect(result.unitPrice, equals(trx.unitPrice));
      expect(result.ticketCount, equals(trx.ticketCount));
      expect(result.subtotal, equals(trx.subtotal));
      expect(result.discountAmount, equals(trx.discountAmount));
      expect(result.totalPrice, equals(trx.totalPrice));
      expect(result.isEarlyBird, equals(trx.isEarlyBird));
      expect(result.createdAt, equals(trx.createdAt));
    });

    test('TicketModel handles checkedInAt DateTime null and non-null correctly', () {
      final now = DateTime.parse('2026-04-15T15:00:00.000');
      final checkInTime = DateTime.parse('2026-08-15T19:30:00.000');

      // 1. Unchecked ticket (checkedInAt == null)
      final tixUnchecked = TicketModel(
        id: 'tix_888',
        transactionId: 'trx_999',
        eventId: 'evt_100',
        categoryId: 'cat_VIP',
        ticketCode: 'TIX-BALI-VIP-888',
        buyerName: 'I Nyoman Prema Duta',
        buyerPhone: '081234567890',
        eventNameSnapshot: 'Pesta Musik Bali',
        categoryNameSnapshot: 'VIP Front Row',
        isCheckedIn: false,
        checkedInAt: null,
        createdAt: now,
      );

      final mapUnchecked = tixUnchecked.toMap();
      expect(mapUnchecked['checked_in_at'], isNull);
      final resultUnchecked = TicketModel.fromMap(mapUnchecked);
      expect(resultUnchecked.isCheckedIn, isFalse);
      expect(resultUnchecked.checkedInAt, isNull);
      expect(resultUnchecked.createdAt, equals(now));

      // 2. Checked-in ticket (checkedInAt != null)
      final tixChecked = TicketModel(
        id: 'tix_888',
        transactionId: 'trx_999',
        eventId: 'evt_100',
        categoryId: 'cat_VIP',
        ticketCode: 'TIX-BALI-VIP-888',
        buyerName: 'I Nyoman Prema Duta',
        buyerPhone: '081234567890',
        eventNameSnapshot: 'Pesta Musik Bali',
        categoryNameSnapshot: 'VIP Front Row',
        isCheckedIn: true,
        checkedInAt: checkInTime,
        createdAt: now,
      );

      final mapChecked = tixChecked.toMap();
      expect(mapChecked['checked_in_at'], equals(checkInTime.toIso8601String()));
      final resultChecked = TicketModel.fromMap(mapChecked);
      expect(resultChecked.isCheckedIn, isTrue);
      expect(resultChecked.checkedInAt, equals(checkInTime));
      expect(resultChecked.createdAt, equals(now));
    });
  });
}
