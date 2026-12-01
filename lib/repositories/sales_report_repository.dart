import '../core/database/database_helper.dart';
import '../models/event_model.dart';
import '../models/sales_report_model.dart';
import '../models/ticket_category_model.dart';

class SalesReportRepository {
  final DatabaseHelper _dbHelper;

  SalesReportRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Builds sales reports directly from SQLite events, categories, tickets, and transactions.
  /// Revenue strictly uses `transactions.total_price` (actual amount paid after discounts).
  Future<List<EventSalesReport>> getSalesReports({String? eventId}) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> eventRows;
    if (eventId != null && eventId.isNotEmpty) {
      eventRows = await db.query(
        'events',
        where: 'id = ?',
        whereArgs: [eventId],
      );
    } else {
      eventRows = await db.rawQuery('''
        SELECT DISTINCT e.*
        FROM events e
        WHERE e.is_deleted = 0
           OR EXISTS (SELECT 1 FROM transactions t WHERE t.event_id = e.id)
        ORDER BY e.is_deleted ASC, e.event_date ASC
      ''');
    }

    if (eventRows.isEmpty) return [];

    final List<EventSalesReport> reports = [];

    for (final eventMap in eventRows) {
      final event = EventModel.fromMap(eventMap);

      final categoryRows = await db.rawQuery('''
        SELECT DISTINCT c.*
        FROM ticket_categories c
        WHERE c.event_id = ?
          AND (
            c.is_deleted = 0
            OR EXISTS (SELECT 1 FROM transactions t WHERE t.category_id = c.id)
            OR EXISTS (SELECT 1 FROM tickets tk WHERE tk.category_id = c.id)
          )
        ORDER BY c.is_deleted ASC, c.price ASC
      ''', [event.id]);

      // Aggregate ticket counts independently from transactions to avoid 1-to-N join multiplication.
      final ticketAggRows = await db.rawQuery('''
        SELECT category_id,
               COUNT(*) AS sold_count,
               COALESCE(SUM(CASE WHEN is_checked_in = 1 THEN 1 ELSE 0 END), 0) AS checked_in_count
        FROM tickets
        WHERE event_id = ?
        GROUP BY category_id
      ''', [event.id]);

      final Map<String, ({int soldCount, int checkedInCount})> ticketAggByCat = {
        for (final row in ticketAggRows)
          row['category_id'] as String: (
            soldCount: (row['sold_count'] as num?)?.toInt() ?? 0,
            checkedInCount: (row['checked_in_count'] as num?)?.toInt() ?? 0,
          ),
      };

      // Aggregate actual revenue (post-discount total_price) per category from transactions.
      final trxAggRows = await db.rawQuery('''
        SELECT category_id,
               COALESCE(SUM(subtotal), 0) AS total_subtotal,
               COALESCE(SUM(discount_amount), 0) AS total_discount,
               COALESCE(SUM(total_price), 0) AS actual_revenue
        FROM transactions
        WHERE event_id = ?
        GROUP BY category_id
      ''', [event.id]);

      final Map<String, ({int subtotal, int discount, int revenue})> trxAggByCat = {
        for (final row in trxAggRows)
          row['category_id'] as String: (
            subtotal: (row['total_subtotal'] as num?)?.toInt() ?? 0,
            discount: (row['total_discount'] as num?)?.toInt() ?? 0,
            revenue: (row['actual_revenue'] as num?)?.toInt() ?? 0,
          ),
      };

      final List<CategorySalesReport> categoryReports = [];
      int totalSold = 0;
      int totalQuota = 0;
      int totalRemainingQuota = 0;
      int totalCheckedIn = 0;
      int totalSubtotal = 0;
      int totalDiscount = 0;
      int totalRevenue = 0;

      for (final catMap in categoryRows) {
        final cat = TicketCategoryModel.fromMap(catMap);
        final tAgg = ticketAggByCat[cat.id];
        final xAgg = trxAggByCat[cat.id];

        final soldCount = tAgg?.soldCount ?? 0;
        final checkedInCount = tAgg?.checkedInCount ?? 0;
        final remainingQuota = (cat.quota - soldCount) < 0 ? 0 : (cat.quota - soldCount);
        final subtotal = xAgg?.subtotal ?? 0;
        final discount = xAgg?.discount ?? 0;
        final revenue = xAgg?.revenue ?? 0;

        categoryReports.add(
          CategorySalesReport(
            categoryId: cat.id,
            categoryName: cat.name,
            unitPrice: cat.price,
            totalQuota: cat.quota,
            soldCount: soldCount,
            remainingQuota: remainingQuota,
            checkedInCount: checkedInCount,
            totalSubtotal: subtotal,
            totalDiscount: discount,
            actualRevenue: revenue,
            isDeleted: cat.isDeleted,
          ),
        );

        totalSold += soldCount;
        if (!cat.isDeleted) {
          totalQuota += cat.quota;
          totalRemainingQuota += remainingQuota;
        }
        totalCheckedIn += checkedInCount;
        totalSubtotal += subtotal;
        totalDiscount += discount;
        totalRevenue += revenue;
      }

      reports.add(
        EventSalesReport(
          eventId: event.id,
          eventName: event.name,
          eventDate: event.eventDate,
          isDeleted: event.isDeleted,
          totalTicketsSold: totalSold,
          totalQuota: totalQuota,
          totalRemainingQuota: totalRemainingQuota,
          totalCheckedIn: totalCheckedIn,
          totalSubtotal: totalSubtotal,
          totalDiscount: totalDiscount,
          totalRevenue: totalRevenue,
          categories: categoryReports,
        ),
      );
    }

    return reports;
  }
}
