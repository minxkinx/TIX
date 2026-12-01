import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/errors/exceptions.dart';
import '../core/theme/app_theme.dart';
import '../models/ticket_category_model.dart';
import '../providers/event_provider.dart';
import '../providers/ticket_category_provider.dart';
import 'category_form_dialog.dart';

class EventDetailScreen extends ConsumerWidget {
  final String eventId;

  const EventDetailScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));
    final categoriesAsync = ref.watch(eventCategoriesProvider(eventId));

    final DateFormat dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');
    final NumberFormat currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Acara & Kategori'),
      ),
      body: eventAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
                const SizedBox(height: 12),
                Text('Gagal memuat acara: $err', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(eventDetailProvider(eventId)),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (event) {
          if (event == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event_busy_outlined, size: 56, color: AppTheme.textSecondary),
                    SizedBox(height: 12),
                    Text(
                      'Acara tidak ditemukan.',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            );
          }

          final isEarlyBirdActive = event.isEarlyBirdEligible(DateTime.now());

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Event Header Card
                Card(
                  color: AppTheme.surfaceColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isEarlyBirdActive
                          ? AppTheme.primaryColor.withValues(alpha: 0.5)
                          : AppTheme.borderColor,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                event.name,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: isEarlyBirdActive
                                    ? AppTheme.primaryColor.withValues(alpha: 0.16)
                                    : AppTheme.cardColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isEarlyBirdActive
                                      ? AppTheme.primaryColor
                                      : AppTheme.borderColor,
                                ),
                              ),
                              child: Text(
                                isEarlyBirdActive ? 'Early Bird (-20%)' : 'Harga Normal',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isEarlyBirdActive
                                      ? AppTheme.primaryLightColor
                                      : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(Icons.calendar_month, size: 18, color: AppTheme.primaryColor),
                            const SizedBox(width: 8),
                            Text('Tanggal: ${dateFormat.format(event.eventDate)}'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.timer_outlined, size: 18, color: AppTheme.primaryLightColor),
                            const SizedBox(width: 8),
                            Text('Batas Early Bird: ${dateFormat.format(event.earlyBirdDeadline)}'),
                          ],
                        ),
                        if (event.location != null && event.location!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 18, color: AppTheme.textSecondary),
                              const SizedBox(width: 8),
                              Expanded(child: Text('Lokasi: ${event.location!}')),
                            ],
                          ),
                        ],
                        if (event.description != null && event.description!.isNotEmpty) ...[
                          const Divider(height: 24),
                          Text(
                            event.description!,
                            style: const TextStyle(color: AppTheme.textSecondary, height: 1.4),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => context.push('/purchase?eventId=${event.id}'),
                                icon: const Icon(Icons.point_of_sale_outlined, size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Catat Pembelian'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => context.push('/events/${event.id}/tickets'),
                                icon: const Icon(Icons.qr_code_2, size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Tiket & QR'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Categories Section Header
                Row(
                  children: [
                    const Text(
                      'Kategori Tiket',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Muat Ulang Kategori',
                      onPressed: () {
                        ref.invalidate(eventDetailProvider(eventId));
                        ref.read(eventCategoriesProvider(eventId).notifier).refresh();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Categories List
                categoriesAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Gagal memuat kategori: $err',
                        style: const TextStyle(color: AppTheme.errorColor),
                      ),
                    ),
                  ),
                  data: (categories) {
                    if (categories.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            children: [
                              const Icon(Icons.category_outlined, size: 48, color: AppTheme.primaryColor),
                              const SizedBox(height: 12),
                              const Text(
                                'Belum ada kategori tiket untuk acara ini.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  final newCat = await showDialog<TicketCategoryModel>(
                                    context: context,
                                    builder: (_) => CategoryFormDialog(eventId: eventId),
                                  );
                                  if (newCat != null) {
                                    await ref.read(eventCategoriesProvider(eventId).notifier).addCategory(newCat);
                                  }
                                },
                                icon: const Icon(Icons.add),
                                label: const Text('Tambah Kategori Pertama'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final soldAsync = ref.watch(categorySoldCountProvider(cat.id));

                        return soldAsync.when(
                          loading: () => const Card(
                            margin: EdgeInsets.only(bottom: 12),
                            child: ListTile(title: Text('Memuat kuota...')),
                          ),
                          error: (_, __) => const Card(
                            margin: EdgeInsets.only(bottom: 12),
                            child: ListTile(title: Text('Gagal memuat kuota')),
                          ),
                          data: (soldCount) {
                            final remainingQuota = cat.quota - soldCount;
                            final remainingSafe = remainingQuota < 0 ? 0 : remainingQuota;
                            final progress = cat.quota > 0 ? (soldCount / cat.quota).clamp(0.0, 1.0) : 1.0;
                            final isLowQuota = remainingSafe <= 5 && remainingSafe > 0;
                            final isSoldOut = remainingSafe == 0;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            cat.name,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          currencyFormat.format(cat.price),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.primaryLightColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Text(
                                          'Terjual: $soldCount / Kuota: ${cat.quota}',
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: isSoldOut
                                                ? AppTheme.errorColor.withValues(alpha: 0.16)
                                                : (isLowQuota
                                                    ? AppTheme.primaryColor.withValues(alpha: 0.18)
                                                    : AppTheme.successColor.withValues(alpha: 0.16)),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            isSoldOut ? 'HABIS' : 'Sisa $remainingSafe Tiket',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: isSoldOut
                                                  ? AppTheme.errorColor
                                                  : (isLowQuota
                                                      ? AppTheme.primaryLightColor
                                                      : AppTheme.successColor),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 6,
                                        backgroundColor: AppTheme.borderColor,
                                        color: isSoldOut
                                            ? AppTheme.errorColor
                                            : (isLowQuota
                                                ? AppTheme.primaryLightColor
                                                : AppTheme.primaryColor),
                                      ),
                                    ),
                                    const Divider(height: 20),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 4,
                                      runSpacing: 8,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TextButton.icon(
                                              onPressed: () async {
                                                final updatedCat = await showDialog<TicketCategoryModel>(
                                                  context: context,
                                                  builder: (_) => CategoryFormDialog(
                                                    eventId: eventId,
                                                    category: cat,
                                                  ),
                                                );
                                                if (updatedCat != null) {
                                                  try {
                                                    await ref
                                                        .read(eventCategoriesProvider(eventId).notifier)
                                                        .updateCategory(updatedCat);
                                                  } catch (e) {
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(context).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            e is QuotaValidationException
                                                                ? e.message
                                                                : 'Gagal mengubah kategori: $e',
                                                          ),
                                                          backgroundColor: AppTheme.errorColor,
                                                        ),
                                                      );
                                                    }
                                                  }
                                                }
                                              },
                                              icon: const Icon(Icons.edit_outlined, size: 16),
                                              label: const Text('Edit'),
                                            ),
                                            TextButton.icon(
                                              onPressed: () async {
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (_) => AlertDialog(
                                                    title: const Text('Hapus Kategori Tiket'),
                                                    content: Text(
                                                      'Apakah Anda yakin ingin menghapus kategori "${cat.name}"? Data transaksi lama tetap tersimpan.',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () => Navigator.of(context).pop(false),
                                                        child: const Text('Batal'),
                                                      ),
                                                      ElevatedButton(
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: AppTheme.errorColor,
                                                          foregroundColor: Colors.white,
                                                        ),
                                                        onPressed: () => Navigator.of(context).pop(true),
                                                        child: const Text('Hapus'),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirm == true) {
                                                  await ref
                                                      .read(eventCategoriesProvider(eventId).notifier)
                                                      .deleteCategory(cat.id);
                                                }
                                              },
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 16,
                                                color: AppTheme.errorColor,
                                              ),
                                              label: const Text(
                                                'Hapus',
                                                style: TextStyle(color: AppTheme.errorColor),
                                              ),
                                            ),
                                          ],
                                        ),
                                        ElevatedButton.icon(
                                          onPressed: isSoldOut
                                              ? null
                                              : () => context.push(
                                                    '/purchase?eventId=$eventId&categoryId=${cat.id}',
                                                  ),
                                          icon: const Icon(Icons.point_of_sale_outlined, size: 16),
                                          label: const Text('Catat'),
                                          style: ElevatedButton.styleFrom(
                                            minimumSize: const Size(84, 36),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final newCategory = await showDialog<TicketCategoryModel>(
            context: context,
            builder: (_) => CategoryFormDialog(eventId: eventId),
          );
          if (newCategory != null) {
            await ref.read(eventCategoriesProvider(eventId).notifier).addCategory(newCategory);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text(
          'Tambah Kategori',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
