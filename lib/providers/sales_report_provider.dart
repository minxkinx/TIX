import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/sales_report_model.dart';
import '../repositories/sales_report_repository.dart';

final salesReportRepositoryProvider = Provider<SalesReportRepository>((ref) {
  return SalesReportRepository();
});

final salesReportsProvider =
    FutureProvider.family<List<EventSalesReport>, String?>((ref, eventId) async {
  final repo = ref.watch(salesReportRepositoryProvider);
  return await repo.getSalesReports(eventId: eventId);
});
