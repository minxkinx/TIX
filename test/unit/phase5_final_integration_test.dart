import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tix/core/database/database_helper.dart';
import 'package:tix/core/errors/exceptions.dart';
import 'package:tix/core/utils/qr_code_helper.dart';
import 'package:tix/models/event_model.dart';
import 'package:tix/models/ticket_category_model.dart';
import 'package:tix/repositories/event_repository.dart';
import 'package:tix/repositories/purchase_repository.dart';
import 'package:tix/repositories/sales_report_repository.dart';
import 'package:tix/repositories/ticket_category_repository.dart';
import 'package:tix/repositories/ticket_repository.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tix_phase5_e2e_');
    dbPath = p.join(tempDir.path, 'tix_test.db');
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<Database> openFileDb() async {
    final db = await openDatabase(
      dbPath,
      version: 1,
      onConfigure: (db) async => await DatabaseHelper.configure(db),
      onCreate: (db, version) async => await DatabaseHelper.createSchema(db),
    );
    DatabaseHelper.instance.setTestDatabase(db);
    return db;
  }

  test('End-to-end flow & SQLite persistence across app close and reopen', () async {
    // Session 1: Create Event, Category, Purchase (Early Bird), and Check-in 1 Ticket
    var db = await openFileDb();
    var eventRepo = EventRepository(dbHelper: DatabaseHelper.instance);
    var catRepo = TicketCategoryRepository(dbHelper: DatabaseHelper.instance);
    var purchaseRepo = PurchaseRepository(dbHelper: DatabaseHelper.instance);
    var ticketRepo = TicketRepository(dbHelper: DatabaseHelper.instance);
    var reportRepo = SalesReportRepository(dbHelper: DatabaseHelper.instance);

    final event = EventModel(
      id: 'evt_e2e',
      name: 'Bali Indie Fest',
      eventDate: DateTime(2026, 8, 20),
      earlyBirdDeadline: DateTime(2026, 8, 1),
      location: 'GWK Cultural Park',
      createdAt: DateTime(2026, 7, 1),
    );
    await eventRepo.createEvent(event);

    final category = TicketCategoryModel(
      id: 'cat_e2e_vip',
      eventId: event.id,
      name: 'VIP Pass',
      price: 500000,
      quota: 5,
      createdAt: DateTime(2026, 7, 1),
    );
    await catRepo.createCategory(category);

    // Purchase 2 tickets on Early Bird deadline date (inclusive) -> 20% discount
    final purchase = await purchaseRepo.processPurchase(
      eventId: event.id,
      categoryId: category.id,
      buyerName: 'Made Wijaya',
      buyerPhone: '+62 812-3456-7890',
      requestedCount: 2,
      transactionDate: DateTime(2026, 8, 1, 20, 0),
    );
    expect(purchase.transaction.isEarlyBird, isTrue);
    expect(purchase.transaction.totalPrice, equals(800000));
    expect(purchase.tickets.length, equals(2));

    // Check-in first ticket
    final qrPayload = QrCodeHelper.generatePayload(purchase.tickets.first.ticketCode);
    final checkIn1 = await ticketRepo.checkInTicket(qrPayload);
    expect(checkIn1.status, equals(CheckInStatus.success));

    // Close DB (simulate app closed)
    await db.close();

    // Session 2: Reopen DB from disk and verify full persistence + rules
    db = await openFileDb();
    eventRepo = EventRepository(dbHelper: DatabaseHelper.instance);
    catRepo = TicketCategoryRepository(dbHelper: DatabaseHelper.instance);
    purchaseRepo = PurchaseRepository(dbHelper: DatabaseHelper.instance);
    ticketRepo = TicketRepository(dbHelper: DatabaseHelper.instance);
    reportRepo = SalesReportRepository(dbHelper: DatabaseHelper.instance);

    final persistedEvent = await eventRepo.getEventById(event.id);
    expect(persistedEvent?.name, equals('Bali Indie Fest'));

    final persistedCategories = await catRepo.getCategoriesForEvent(event.id);
    expect(persistedCategories.length, equals(1));

    final persistedTickets = await ticketRepo.getTicketsByEvent(event.id);
    expect(persistedTickets.length, equals(2));

    // Repeated check-in after app reopen must still be blocked
    final checkInDuplicate = await ticketRepo.checkInTicket(qrPayload);
    expect(checkInDuplicate.status, equals(CheckInStatus.alreadyCheckedIn));

    // Max 4 tickets per phone per event still enforced after reopen (2 + 3 = 5 > 4)
    expect(
      () => purchaseRepo.processPurchase(
        eventId: event.id,
        categoryId: category.id,
        buyerName: 'Made Wijaya',
        buyerPhone: '081234567890',
        requestedCount: 3,
        transactionDate: DateTime(2026, 8, 5),
      ),
      throwsA(isA<PurchaseLimitException>()),
    );

    // Remaining quota check: 5 - 2 = 3 remaining, requesting 4 must be rejected
    expect(
      () => purchaseRepo.processPurchase(
        eventId: event.id,
        categoryId: category.id,
        buyerName: 'Ketut Sari',
        buyerPhone: '089988776655',
        requestedCount: 4,
        transactionDate: DateTime(2026, 8, 5),
      ),
      throwsA(isA<QuotaValidationException>()),
    );

    // Sales report reflects actual post-discount revenue and check-in state
    final reports = await reportRepo.getSalesReports(eventId: event.id);
    expect(reports.length, equals(1));
    final report = reports.first;
    expect(report.totalTicketsSold, equals(2));
    expect(report.totalRemainingQuota, equals(3));
    expect(report.totalCheckedIn, equals(1));
    expect(report.totalRevenue, equals(800000));
  });
}
