import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/event_model.dart';
import '../repositories/event_repository.dart';
import 'sales_report_provider.dart';

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepository();
});

class EventListNotifier extends AsyncNotifier<List<EventModel>> {
  @override
  Future<List<EventModel>> build() async {
    final repo = ref.watch(eventRepositoryProvider);
    return await repo.getAllEvents();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(eventRepositoryProvider);
      return await repo.getAllEvents();
    });
  }

  Future<void> addEvent(EventModel event) async {
    final repo = ref.read(eventRepositoryProvider);
    await repo.createEvent(event);
    ref.invalidate(salesReportsProvider);
    await refresh();
  }

  Future<void> updateEvent(EventModel event) async {
    final repo = ref.read(eventRepositoryProvider);
    await repo.updateEvent(event);
    ref.invalidate(eventDetailProvider(event.id));
    ref.invalidate(salesReportsProvider);
    await refresh();
  }

  Future<void> deleteEvent(String id) async {
    final repo = ref.read(eventRepositoryProvider);
    await repo.softDeleteEvent(id);
    ref.invalidate(eventDetailProvider(id));
    ref.invalidate(salesReportsProvider);
    await refresh();
  }
}

final eventListProvider = AsyncNotifierProvider<EventListNotifier, List<EventModel>>(() {
  return EventListNotifier();
});

final eventDetailProvider = FutureProvider.family<EventModel?, String>((ref, eventId) async {
  final repo = ref.watch(eventRepositoryProvider);
  return await repo.getEventById(eventId);
});
