import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/phone_formatter.dart';
import '../repositories/purchase_repository.dart';
import 'sales_report_provider.dart';
import 'ticket_category_provider.dart';
import 'ticket_provider.dart';

final purchaseRepositoryProvider = Provider<PurchaseRepository>((ref) {
  return PurchaseRepository();
});

class PurchaseNotifier extends StateNotifier<AsyncValue<PurchaseResult?>> {
  final Ref ref;

  PurchaseNotifier(this.ref) : super(const AsyncValue.data(null));

  Future<PurchaseResult?> submitPurchase({
    required String eventId,
    required String categoryId,
    required String buyerName,
    required String buyerPhone,
    required int requestedCount,
    DateTime? transactionDate,
  }) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(purchaseRepositoryProvider);
      final result = await repo.processPurchase(
        eventId: eventId,
        categoryId: categoryId,
        buyerName: buyerName,
        buyerPhone: buyerPhone,
        requestedCount: requestedCount,
        transactionDate: transactionDate,
      );
      state = AsyncValue.data(result);

      // Keep category quota, buyer limit, ticket list, and sales reports in sync
      ref.invalidate(categorySoldCountProvider(categoryId));
      ref.invalidate(
        phoneBoughtCountProvider((
          phone: PhoneFormatter.normalize(buyerPhone),
          eventId: eventId,
        )),
      );
      ref.invalidate(eventTicketsProvider(eventId));
      ref.invalidate(salesReportsProvider);

      return result;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

final purchaseNotifierProvider = StateNotifierProvider<PurchaseNotifier, AsyncValue<PurchaseResult?>>((ref) {
  return PurchaseNotifier(ref);
});

final phoneBoughtCountProvider = FutureProvider.family<int, ({String phone, String eventId})>((ref, arg) async {
  if (arg.phone.isEmpty || arg.eventId.isEmpty) return 0;
  final repo = ref.watch(purchaseRepositoryProvider);
  return await repo.getBoughtTicketCountForPhoneAndEvent(arg.phone, arg.eventId);
});
