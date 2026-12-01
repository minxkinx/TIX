import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tix/core/database/database_helper.dart';
import 'package:tix/core/utils/qr_code_helper.dart';
import 'package:tix/core/utils/ticket_code_generator.dart';
import 'package:tix/models/event_model.dart';
import 'package:tix/models/ticket_category_model.dart';
import 'package:tix/repositories/event_repository.dart';
import 'package:tix/repositories/purchase_repository.dart';
import 'package:tix/repositories/sales_report_repository.dart';
import 'package:tix/repositories/ticket_repository.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late PurchaseRepository purchaseRepo;
  late TicketRepository ticketRepo;
  late SalesReportRepository reportRepo;
  late EventRepository eventRepo;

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
    ticketRepo = TicketRepository(dbHelper: DatabaseHelper.instance);
    reportRepo = SalesReportRepository(dbHelper: DatabaseHelper.instance);
    eventRepo = EventRepository(dbHelper: DatabaseHelper.instance);

    await db.insert(
      'events',
      EventModel(
        id: 'evt_A',
        name: 'Konser Musik Jazz A',
        eventDate: DateTime(2026, 5, 10),
        earlyBirdDeadline: DateTime(2026, 5, 1),
        location: 'Balai Sarbini',
        createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
      ).toMap(),
    );

    await db.insert(
      'events',
      EventModel(
        id: 'evt_B',
        name: 'Festival Rock B',
        eventDate: DateTime(2026, 6, 20),
        earlyBirdDeadline: DateTime(2026, 6, 1),
        location: 'GBK Senayan',
        createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
      ).toMap(),
    );

    await db.insert(
      'ticket_categories',
      TicketCategoryModel(
        id: 'cat_Fest_A',
        eventId: 'evt_A',
        name: 'Festival',
        price: 500000,
        quota: 100,
        createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
      ).toMap(),
    );

    await db.insert(
      'ticket_categories',
      TicketCategoryModel(
        id: 'cat_VIP_A',
        eventId: 'evt_A',
        name: 'VIP',
        price: 1200000,
        quota: 10,
        createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
      ).toMap(),
    );

    await db.insert(
      'ticket_categories',
      TicketCategoryModel(
        id: 'cat_Rock_B',
        eventId: 'evt_B',
        name: 'Rock Presale',
        price: 300000,
        quota: 50,
        createdAt: DateTime.parse('2026-01-01T00:00:00.000'),
      ).toMap(),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('1. QR Code Generator & Normalization Tests', () {
    test('generatePayload returns trimmed ticket_code for valid ticket', () {
      const code = 'TIX-EVTA-CATF-ABC234';
      expect(QrCodeHelper.generatePayload('  $code  '), equals(code));
    });

    test('generatePayload throws ArgumentError when ticket_code is empty', () {
      expect(() => QrCodeHelper.generatePayload(''), throwsArgumentError);
      expect(() => QrCodeHelper.generatePayload('   '), throwsArgumentError);
    });

    test('normalizeScannedCode trims whitespace and uppercases code', () {
      expect(
        QrCodeHelper.normalizeScannedCode('  tix-evta-catf-abc234\n'),
        equals('TIX-EVTA-CATF-ABC234'),
      );
      expect(QrCodeHelper.normalizeScannedCode(null), equals(''));
      expect(QrCodeHelper.isValidTicketCode('TIX-123'), isTrue);
      expect(QrCodeHelper.isValidTicketCode('   '), isFalse);
    });

    test('each purchased ticket produces unique ticket_code and distinct QR payload', () async {
      final purchase = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Budi',
        buyerPhone: '081234567890',
        requestedCount: 3,
        transactionDate: DateTime(2026, 4, 15),
      );

      final payloads = purchase.tickets
          .map((t) => QrCodeHelper.generatePayload(t.ticketCode))
          .toSet();

      expect(payloads.length, equals(3));
      for (final p in payloads) {
        expect(p.startsWith('TIX-'), isTrue);
      }
      expect(
        TicketCodeGenerator.generateCandidate(eventId: 'evt_A', categoryId: 'cat_Fest_A'),
        startsWith('TIX-EVT_-CAT_-'),
      );
    });
  });

  group('2. Check-in Validation & Duplicate Prevention Tests', () {
    test('valid ticket succeeds check-in and persists status & timestamp in SQLite', () async {
      final purchase = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Siti Aminah',
        buyerPhone: '081299988877',
        requestedCount: 1,
        transactionDate: DateTime(2026, 4, 10),
      );
      final ticketCode = purchase.tickets.first.ticketCode;
      final checkInAt = DateTime(2026, 5, 10, 18, 30, 0);

      final result = await ticketRepo.checkInTicket(ticketCode, checkInTime: checkInAt);

      expect(result.status, equals(CheckInStatus.success));
      expect(result.ticket, isNotNull);
      expect(result.ticket!.isCheckedIn, isTrue);
      expect(result.ticket!.checkedInAt, equals(checkInAt));

      final stored = await ticketRepo.getTicketByCode(ticketCode);
      expect(stored, isNotNull);
      expect(stored!.isCheckedIn, isTrue);
      expect(stored.checkedInAt, equals(checkInAt));
    });

    test('manual check-in handles lowercase and surrounding whitespace', () async {
      final purchase = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_VIP_A',
        buyerName: 'Andi',
        buyerPhone: '081211122233',
        requestedCount: 1,
        transactionDate: DateTime(2026, 4, 10),
      );
      final rawInput = '  ${purchase.tickets.first.ticketCode.toLowerCase()}  ';

      final result = await ticketRepo.checkInTicket(rawInput);

      expect(result.status, equals(CheckInStatus.success));
      expect(result.ticket?.ticketCode, equals(purchase.tickets.first.ticketCode));
    });

    test('unknown ticket code returns CheckInStatus.notFound', () async {
      final result = await ticketRepo.checkInTicket('TIX-XXXX-YYYY-ZZZZZZ');

      expect(result.status, equals(CheckInStatus.notFound));
      expect(result.ticket, isNull);
    });

    test('blank ticket code returns CheckInStatus.invalidInput', () async {
      final result = await ticketRepo.checkInTicket('   ');

      expect(result.status, equals(CheckInStatus.invalidInput));
      expect(result.ticket, isNull);
    });

    test('repeated check-in is rejected and keeps original checked_in_at timestamp', () async {
      final purchase = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Dewi',
        buyerPhone: '081344455566',
        requestedCount: 1,
        transactionDate: DateTime(2026, 4, 10),
      );
      final ticketCode = purchase.tickets.first.ticketCode;
      final firstTime = DateTime(2026, 5, 10, 19, 0, 0);
      final secondTime = DateTime(2026, 5, 10, 19, 5, 0);

      final firstResult = await ticketRepo.checkInTicket(ticketCode, checkInTime: firstTime);
      expect(firstResult.status, equals(CheckInStatus.success));

      final secondResult = await ticketRepo.checkInTicket(ticketCode, checkInTime: secondTime);
      expect(secondResult.status, equals(CheckInStatus.alreadyCheckedIn));
      expect(secondResult.ticket, isNotNull);
      expect(secondResult.ticket!.isCheckedIn, isTrue);
      expect(secondResult.ticket!.checkedInAt, equals(firstTime));
    });

    test('concurrent repeated scans allow strictly one check-in success', () async {
      final purchase = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Raka',
        buyerPhone: '081377788899',
        requestedCount: 1,
        transactionDate: DateTime(2026, 4, 10),
      );
      final ticketCode = purchase.tickets.first.ticketCode;

      final results = await Future.wait(
        List.generate(5, (_) => ticketRepo.checkInTicket(ticketCode)),
      );

      final successCount = results.where((r) => r.status == CheckInStatus.success).length;
      final duplicateCount =
          results.where((r) => r.status == CheckInStatus.alreadyCheckedIn).length;

      expect(successCount, equals(1));
      expect(duplicateCount, equals(4));
    });
  });

  group('3. Sales Report Calculation Tests (SQLite Data & Post-Discount Revenue)', () {
    test('returns zeroed metrics when events exist without transactions', () async {
      final reports = await reportRepo.getSalesReports(eventId: 'evt_A');

      expect(reports.length, equals(1));
      final report = reports.first;
      expect(report.totalTicketsSold, equals(0));
      expect(report.totalQuota, equals(110));
      expect(report.totalRemainingQuota, equals(110));
      expect(report.totalRevenue, equals(0));
      expect(report.categories.length, equals(2));
      expect(report.categories[0].soldCount, equals(0));
      expect(report.categories[0].remainingQuota, equals(100));
    });

    test('calculates sold count, remaining quota, and post-discount revenue accurately', () async {
      // 1. Early Bird 20% purchase: 2 Festival @ 500k = 1,000k - 200k = 800k
      final earlyPurchase = await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Buyer Early',
        buyerPhone: '081111111111',
        requestedCount: 2,
        transactionDate: DateTime(2026, 4, 15),
      );

      // 2. Normal price purchase: 1 Festival @ 500k = 500k
      await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_Fest_A',
        buyerName: 'Buyer Normal',
        buyerPhone: '082222222222',
        requestedCount: 1,
        transactionDate: DateTime(2026, 5, 5),
      );

      // 3. Normal price VIP purchase: 2 VIP @ 1,200k = 2,400k
      await purchaseRepo.processPurchase(
        eventId: 'evt_A',
        categoryId: 'cat_VIP_A',
        buyerName: 'Buyer VIP',
        buyerPhone: '083333333333',
        requestedCount: 2,
        transactionDate: DateTime(2026, 5, 5),
      );

      // Check in 1 of the Festival tickets
      await ticketRepo.checkInTicket(earlyPurchase.tickets.first.ticketCode);

      // Add a transaction to Event B to ensure isolation per event
      await purchaseRepo.processPurchase(
        eventId: 'evt_B',
        categoryId: 'cat_Rock_B',
        buyerName: 'Buyer Rock',
        buyerPhone: '084444444444',
        requestedCount: 4,
        transactionDate: DateTime(2026, 5, 10), // Early Bird for Event B (4*300k*0.8 = 960k)
      );

      final reportA = (await reportRepo.getSalesReports(eventId: 'evt_A')).first;

      expect(reportA.totalTicketsSold, equals(5));
      expect(reportA.totalQuota, equals(110));
      expect(reportA.totalRemainingQuota, equals(105));
      expect(reportA.totalCheckedIn, equals(1));
      expect(reportA.totalSubtotal, equals(3900000));
      expect(reportA.totalDiscount, equals(200000));
      expect(reportA.totalRevenue, equals(3700000)); // Actual post-discount revenue!

      final festCat = reportA.categories.firstWhere((c) => c.categoryId == 'cat_Fest_A');
      expect(festCat.soldCount, equals(3));
      expect(festCat.remainingQuota, equals(97));
      expect(festCat.checkedInCount, equals(1));
      expect(festCat.actualRevenue, equals(1300000));

      final vipCat = reportA.categories.firstWhere((c) => c.categoryId == 'cat_VIP_A');
      expect(vipCat.soldCount, equals(2));
      expect(vipCat.remainingQuota, equals(8));
      expect(vipCat.actualRevenue, equals(2400000));

      // Verify Event B multi-ticket transaction (4 tickets) does not multiply revenue
      final reportB = (await reportRepo.getSalesReports(eventId: 'evt_B')).first;
      expect(reportB.totalTicketsSold, equals(4));
      expect(reportB.totalRemainingQuota, equals(46));
      expect(reportB.totalSubtotal, equals(1200000));
      expect(reportB.totalDiscount, equals(240000));
      expect(reportB.totalRevenue, equals(960000));
    });

    test('preserves historical sales report after event is soft-deleted', () async {
      await purchaseRepo.processPurchase(
        eventId: 'evt_B',
        categoryId: 'cat_Rock_B',
        buyerName: 'Historical Buyer',
        buyerPhone: '085555555555',
        requestedCount: 2,
        transactionDate: DateTime(2026, 6, 10),
      );

      await eventRepo.softDeleteEvent('evt_B');

      final reports = await reportRepo.getSalesReports();
      final deletedReport = reports.firstWhere((r) => r.eventId == 'evt_B');

      expect(deletedReport.isDeleted, isTrue);
      expect(deletedReport.totalTicketsSold, equals(2));
      expect(deletedReport.totalRevenue, equals(600000));
    });
  });
}
