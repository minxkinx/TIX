import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ticket_model.dart';
import '../repositories/ticket_repository.dart';
import 'sales_report_provider.dart';

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepository();
});

final ticketDetailProvider = FutureProvider.family<TicketModel?, String>((ref, ticketCode) async {
  final repo = ref.watch(ticketRepositoryProvider);
  return await repo.getTicketByCode(ticketCode);
});

final eventTicketsProvider = FutureProvider.family<List<TicketModel>, String>((ref, eventId) async {
  final repo = ref.watch(ticketRepositoryProvider);
  return await repo.getTicketsByEvent(eventId);
});

class CheckInNotifier extends StateNotifier<AsyncValue<CheckInResult?>> {
  final Ref _ref;

  CheckInNotifier(this._ref) : super(const AsyncValue.data(null));

  Future<CheckInResult> verifyAndCheckIn(String rawCode) async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(ticketRepositoryProvider);
      final result = await repo.checkInTicket(rawCode);
      state = AsyncValue.data(result);

      if (result.status == CheckInStatus.success && result.ticket != null) {
        final ticket = result.ticket!;
        _ref.invalidate(ticketDetailProvider(ticket.ticketCode));
        _ref.invalidate(eventTicketsProvider(ticket.eventId));
        _ref.invalidate(salesReportsProvider);
      }
      return result;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  void clearResult() {
    state = const AsyncValue.data(null);
  }
}

final checkInNotifierProvider =
    StateNotifierProvider<CheckInNotifier, AsyncValue<CheckInResult?>>((ref) {
  return CheckInNotifier(ref);
});
