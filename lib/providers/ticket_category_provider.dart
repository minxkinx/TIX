import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ticket_category_model.dart';
import '../repositories/ticket_category_repository.dart';
import 'sales_report_provider.dart';

final ticketCategoryRepositoryProvider = Provider<TicketCategoryRepository>((ref) {
  return TicketCategoryRepository();
});

class TicketCategoryListNotifier extends FamilyAsyncNotifier<List<TicketCategoryModel>, String> {
  @override
  Future<List<TicketCategoryModel>> build(String arg) async {
    final repo = ref.watch(ticketCategoryRepositoryProvider);
    return await repo.getCategoriesForEvent(arg);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(ticketCategoryRepositoryProvider);
      return await repo.getCategoriesForEvent(arg);
    });
  }

  Future<void> addCategory(TicketCategoryModel category) async {
    final repo = ref.read(ticketCategoryRepositoryProvider);
    await repo.createCategory(category);
    ref.invalidate(salesReportsProvider);
    await refresh();
  }

  Future<void> updateCategory(TicketCategoryModel category) async {
    final repo = ref.read(ticketCategoryRepositoryProvider);
    await repo.updateCategory(category);
    ref.invalidate(categorySoldCountProvider(category.id));
    ref.invalidate(salesReportsProvider);
    await refresh();
  }

  Future<void> deleteCategory(String id) async {
    final repo = ref.read(ticketCategoryRepositoryProvider);
    await repo.softDeleteCategory(id);
    ref.invalidate(salesReportsProvider);
    await refresh();
  }
}

final eventCategoriesProvider = AsyncNotifierProvider.family<TicketCategoryListNotifier, List<TicketCategoryModel>, String>(() {
  return TicketCategoryListNotifier();
});

final categorySoldCountProvider = FutureProvider.family<int, String>((ref, categoryId) async {
  final repo = ref.watch(ticketCategoryRepositoryProvider);
  return await repo.getSoldCountForCategory(categoryId);
});
