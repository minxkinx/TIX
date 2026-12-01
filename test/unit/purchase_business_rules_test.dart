import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tix/core/database/database_helper.dart';
import 'package:tix/core/errors/exceptions.dart';
import 'package:tix/models/event_model.dart';
import 'package:tix/models/ticket_category_model.dart';
import 'package:tix/repositories/purchase_repository.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late PurchaseRepository purchaseRepo;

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
    purchaseRepo = PurchaseRepository(dbHelper: DatabaseHelper.instance);

    // Seed test master data: Event A (Deadline May 1, 2026) and Event B (Deadline June 1, 2026)
    await db.insert('events', EventModel(
      id: 'evt_A',
      name: 'Konser Musik Jazz A',
      eventDate: DateTime(2026, 5, 10),
      earlyBirdDeadline: DateTime(2026, 5, 1),
      createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
    ).toMap());

    await db.insert('events', EventModel(
      id: 'evt_B',
      name: 'Festival Rock B',
      eventDate: DateTime(2026, 6, 20),
      earlyBirdDeadline: DateTime(2026, 6, 1),
      createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
    ).toMap());

    // Seed Categories
    await db.insert('ticket_categories', TicketCategoryModel(
      id: 'cat_Fest_A',
      eventId: 'evt_A',
      name: 'Festival',
      price: 500000,
      quota: 100,
      createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
    ).toMap());

    await db.insert('ticket_categories', TicketCategoryModel(
      id: 'cat_VIP_A',
      eventId: 'evt_A',
      name: 'VIP',
      price: 1200000,
      quota: 10,
      createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
    ).toMap());

    await db.insert('ticket_categories', TicketCategoryModel(
      id: 'cat_Rock_B',
      eventId: 'evt_B',
      name: 'Rock Presale',
      price: 300000,
      quota: 50,
      createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
    ).toMap());
  });

  tearDown(() async {
    await db.close();
  });

  group('UAS Requirement Business Rules & Purchase Tests', () {
    test('1. Early Bird 20% Discount (UAS Example: 2 Festival tickets @ 500k before deadline)', () async {
      final purchaseDate = DateTime(2026, 4, 15, 14, 0);

      final result = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'I Nyoman Prema Duta',
        buyerPhone: '081234567890',
        requestedCount: 2,
        transactionDate: purchaseDate,
      );

      expect(result.transaction.unitPrice, equals(500000));
      expect(result.transaction.ticketCount, equals(2));
      expect(result.transaction.subtotal, equals(1000000));
      expect(result.transaction.discountAmount, equals(200000));
      expect(result.transaction.totalPrice, equals(800000));
      expect(result.transaction.isEarlyBird, isTrue);
      expect(result.tickets.length, equals(2));
      expect(result.tickets[0].ticketCode, isNot(equals(result.tickets[1].ticketCode)));
    });

    test('2. Normal Price After Deadline (UAS Example: 2 VIP tickets @ 1.2M after deadline)', () async {
      final purchaseDate = DateTime(2026, 5, 2, 10, 0);

      final result = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_VIP_A',
        buyerName: 'I Nyoman Prema Duta',
        buyerPhone: '081234567890',
        requestedCount: 2,
        transactionDate: purchaseDate,
      );

      expect(result.transaction.unitPrice, equals(1200000));
      expect(result.transaction.ticketCount, equals(2));
      expect(result.transaction.subtotal, equals(2400000));
      expect(result.transaction.discountAmount, equals(0));
      expect(result.transaction.totalPrice, equals(2400000));
      expect(result.transaction.isEarlyBird, isFalse);
      expect(result.tickets.length, equals(2));
    });

    test('3. Early Bird Exact Date Boundary (Deadline date 23:59:59 = 20% disc; Day after 00:00:00 = 0% disc)', () async {
      final exactDeadline = DateTime(2026, 5, 1, 23, 59, 59, 999);
      final dayAfter = DateTime(2026, 5, 2, 0, 0, 0);

      final resultOnDeadline = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Buyer 1',
        buyerPhone: '08111111111',
        requestedCount: 1,
        transactionDate: exactDeadline,
      );
      expect(resultOnDeadline.transaction.isEarlyBird, isTrue);
      expect(resultOnDeadline.transaction.discountAmount, equals(100000));

      final resultDayAfter = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Buyer 2',
        buyerPhone: '08222222222',
        requestedCount: 1,
        transactionDate: dayAfter,
      );
      expect(resultDayAfter.transaction.isEarlyBird, isFalse);
      expect(resultDayAfter.transaction.discountAmount, equals(0));
    });

    test('4. Cumulative Purchase Limit (UAS Example: 3 tickets 1st time, 2 tickets 2nd time -> Total 5 > 4 Rejected)', () async {
      final date = DateTime(2026, 4, 15);

      final res1 = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Budi',
        buyerPhone: '081234567890',
        requestedCount: 3,
        transactionDate: date,
      );
      expect(res1.tickets.length, equals(3));

      expect(
        () async {
          await purchaseRepo.processPurchase(
            eventId: 'evt_A',
            categoryId: 'cat_Fest_A',
            buyerName: 'Budi',
            buyerPhone: '081234567890',
            requestedCount: 2,
            transactionDate: date,
          );
        },
        throwsA(isA<PurchaseLimitException>()),
      );
    });

    test('5. Phone Normalization & Cumulative Limit across Categories', () async {
      final date = DateTime(2026, 4, 15);

      await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Ahmad',
        buyerPhone: '+62 812-3456-7890',
        requestedCount: 2,
        transactionDate: date,
      );

      await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_VIP_A',
        buyerName: 'Ahmad',
        buyerPhone: '081234567890',
        requestedCount: 2,
        transactionDate: date,
      );

      expect(
        () async {
          await purchaseRepo.processPurchase(
            eventId: 'evt_A',
            categoryId: 'cat_Fest_A',
            buyerName: 'Ahmad',
            buyerPhone: '0812-3456-7890',
            requestedCount: 1,
            transactionDate: date,
          );
        },
        throwsA(isA<PurchaseLimitException>()),
      );
    });

    test('6. Isolated Limit for Different Events', () async {
      final date = DateTime(2026, 4, 15);

      await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Citra',
        buyerPhone: '08555555555',
        requestedCount: 4,
        transactionDate: date,
      );

      final resEventB = await purchaseRepo.processPurchase(
        eventId: 'evt_B',
        categoryId: 'cat_Rock_B',
        buyerName: 'Citra',
        buyerPhone: '08555555555',
        requestedCount: 3,
        transactionDate: date,
      );

      expect(resEventB.tickets.length, equals(3));
    });

    test('7. Insufficient Quota Protection', () async {
      await db.insert('ticket_categories', TicketCategoryModel(
        id: 'cat_Limited',
        eventId: 'evt_A',
        name: 'Limited Row',
        price: 2000000,
        quota: 2,
        createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
      ).toMap());

      expect(
        () async {
          await purchaseRepo.processPurchase(
            eventId: 'evt_A',
            categoryId: 'cat_Limited',
            buyerName: 'Deni',
            buyerPhone: '08777777777',
            requestedCount: 3,
          );
        },
        throwsA(isA<QuotaValidationException>()),
      );

      final trxs = await db.query('transactions', where: 'category_id = ?', whereArgs: ['cat_Limited']);
      final tixs = await db.query('tickets', where: 'category_id = ?', whereArgs: ['cat_Limited']);
      expect(trxs, isEmpty);
      expect(tixs, isEmpty);
    });
  });
}
