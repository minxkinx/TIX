import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../core/database/database_helper.dart';
import '../core/errors/exceptions.dart';
import '../core/utils/phone_formatter.dart';
import '../core/utils/ticket_code_generator.dart';
import '../models/event_model.dart';
import '../models/ticket_category_model.dart';
import '../models/ticket_model.dart';
import '../models/transaction_model.dart';

class PurchaseResult {
  final TransactionModel transaction;
  final List<TicketModel> tickets;

  PurchaseResult({
    required this.transaction,
    required this.tickets,
  });
}

class PurchaseRepository {
  final DatabaseHelper _dbHelper;
  final Uuid _uuid;

  PurchaseRepository({DatabaseHelper? dbHelper, Uuid? uuid})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _uuid = uuid ?? const Uuid();

  /// Gets the cumulative count of tickets bought by a normalized phone number for a specific event
  Future<int> getBoughtTicketCountForPhoneAndEvent(String buyerPhone, String eventId, {DatabaseExecutor? executor}) async {
    final db = executor ?? await _dbHelper.database;
    final normalizedPhone = PhoneFormatter.normalize(buyerPhone);
    final result = await db.rawQuery(
      'SELECT COUNT(*) as bought_count FROM tickets WHERE buyer_phone = ? AND event_id = ?',
      [normalizedPhone, eventId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Processes a ticket purchase atomically inside a SQLite transaction.
  /// Enforces Early Bird 20% discount, max 4 tickets limit per phone per event, quota validation,
  /// and generates N unique ticket records.
  Future<PurchaseResult> processPurchase({
    required String eventId,
    required String categoryId,
    required String buyerName,
    required String buyerPhone,
    required int requestedCount,
    DateTime? transactionDate,
  }) async {
    final db = await _dbHelper.database;
    final now = transactionDate ?? DateTime.now();

    return await db.transaction((txn) async {
      // 1. Normalize phone number
      final normalizedPhone = PhoneFormatter.normalize(buyerPhone);
      final trimmedBuyerName = buyerName.trim();

      if (trimmedBuyerName.isEmpty) {
        throw Exception("Nama pembeli tidak boleh kosong.");
      }
      if (normalizedPhone.isEmpty || normalizedPhone.length < 9) {
        throw Exception("Nomor HP pembeli tidak valid.");
      }
      if (requestedCount <= 0) {
        throw Exception("Jumlah tiket harus lebih dari 0.");
      }

      // 2. Fetch Event Master Data
      final eventMaps = await txn.query(
        'events',
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [eventId],
      );
      if (eventMaps.isEmpty) {
        throw EventNotFoundException("Acara tidak ditemukan atau telah dihapus.");
      }
      final event = EventModel.fromMap(eventMaps.first);

      // 3. Fetch Category Master Data
      final categoryMaps = await txn.query(
        'ticket_categories',
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [categoryId],
      );
      if (categoryMaps.isEmpty) {
        throw QuotaValidationException("Kategori tiket tidak ditemukan atau telah dihapus.");
      }
      final category = TicketCategoryModel.fromMap(categoryMaps.first);

      // 4. Validate Quota Availability
      final soldResult = await txn.rawQuery(
        'SELECT COUNT(*) as sold_count FROM tickets WHERE category_id = ?',
        [categoryId],
      );
      final soldCount = Sqflite.firstIntValue(soldResult) ?? 0;
      final remainingQuota = category.quota - soldCount;
      if (requestedCount > remainingQuota) {
        throw QuotaValidationException(
          "Gagal melakukan pembelian! Kuota tiket tidak mencukupi. Sisa kuota saat ini: ${remainingQuota < 0 ? 0 : remainingQuota} tiket.",
        );
      }

      // 5. Validate Cumulative Purchase Limit (Max 4 tickets per phone per event)
      final boughtResult = await txn.rawQuery(
        'SELECT COUNT(*) as bought_count FROM tickets WHERE buyer_phone = ? AND event_id = ?',
        [normalizedPhone, eventId],
      );
      final alreadyBought = Sqflite.firstIntValue(boughtResult) ?? 0;
      if (alreadyBought + requestedCount > 4) {
        final availableLimit = 4 - alreadyBought;
        throw PurchaseLimitException(
          "Batas pembelian terlampaui! Maksimal 4 tiket per nomor HP untuk setiap acara. Anda telah membeli $alreadyBought tiket pada acara ini. Sisa batas pembelian: ${availableLimit < 0 ? 0 : availableLimit} tiket.",
        );
      }

      // 6. Calculate Price Metrics & Early Bird Discount (20%)
      final isEarlyBird = event.isEarlyBirdEligible(now);
      final unitPrice = category.price;
      final subtotal = unitPrice * requestedCount;
      final discountAmount = isEarlyBird ? (subtotal * 0.20).round() : 0;
      final totalPrice = subtotal - discountAmount;

      // 7. Insert Transaction Record with Snapshots
      final transactionId = _uuid.v4();
      final transaction = TransactionModel(
        id: transactionId,
        eventId: eventId,
        categoryId: categoryId,
        buyerName: trimmedBuyerName,
        buyerPhone: normalizedPhone,
        eventNameSnapshot: event.name,
        categoryNameSnapshot: category.name,
        unitPrice: unitPrice,
        ticketCount: requestedCount,
        subtotal: subtotal,
        discountAmount: discountAmount,
        totalPrice: totalPrice,
        isEarlyBird: isEarlyBird,
        createdAt: now,
      );
      await txn.insert('transactions', transaction.toMap());

      // 8. Generate N Unique Individual Tickets
      final List<TicketModel> generatedTickets = [];
      for (int i = 0; i < requestedCount; i++) {
        String ticketCode = '';
        bool inserted = false;
        int retryCount = 0;

        while (!inserted && retryCount < 10) {
          ticketCode = TicketCodeGenerator.generateCandidate(
            eventId: eventId,
            categoryId: categoryId,
          );

          try {
            final ticket = TicketModel(
              id: _uuid.v4(),
              transactionId: transactionId,
              eventId: eventId,
              categoryId: categoryId,
              ticketCode: ticketCode,
              buyerName: trimmedBuyerName,
              buyerPhone: normalizedPhone,
              eventNameSnapshot: event.name,
              categoryNameSnapshot: category.name,
              isCheckedIn: false,
              checkedInAt: null,
              createdAt: now,
            );

            await txn.insert('tickets', ticket.toMap());
            generatedTickets.add(ticket);
            inserted = true;
          } on DatabaseException catch (e) {
            final msg = e.toString().toLowerCase();
            if (e.isUniqueConstraintError() && msg.contains('tickets.ticket_code')) {
              retryCount++;
            } else {
              rethrow;
            }
          }
        }

        if (!inserted) {
          throw Exception("Gagal membuat kode tiket unik setelah beberapa kali percobaan.");
        }
      }

      return PurchaseResult(
        transaction: transaction,
        tickets: generatedTickets,
      );
    });
  }
}
