class CategorySalesReport {
  final String categoryId;
  final String categoryName;
  final int unitPrice;
  final int totalQuota;
  final int soldCount;
  final int remainingQuota;
  final int checkedInCount;
  final int totalSubtotal;
  final int totalDiscount;
  final int actualRevenue;
  final bool isDeleted;

  const CategorySalesReport({
    required this.categoryId,
    required this.categoryName,
    required this.unitPrice,
    required this.totalQuota,
    required this.soldCount,
    required this.remainingQuota,
    required this.checkedInCount,
    required this.totalSubtotal,
    required this.totalDiscount,
    required this.actualRevenue,
    this.isDeleted = false,
  });
}

class EventSalesReport {
  final String eventId;
  final String eventName;
  final DateTime eventDate;
  final bool isDeleted;
  final int totalTicketsSold;
  final int totalQuota;
  final int totalRemainingQuota;
  final int totalCheckedIn;
  final int totalSubtotal;
  final int totalDiscount;
  final int totalRevenue;
  final List<CategorySalesReport> categories;

  const EventSalesReport({
    required this.eventId,
    required this.eventName,
    required this.eventDate,
    this.isDeleted = false,
    required this.totalTicketsSold,
    required this.totalQuota,
    required this.totalRemainingQuota,
    required this.totalCheckedIn,
    required this.totalSubtotal,
    required this.totalDiscount,
    required this.totalRevenue,
    required this.categories,
  });
}
