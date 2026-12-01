import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../models/event_model.dart';
import '../providers/event_provider.dart';
import 'event_form_dialog.dart';
import 'widgets/tix_logo.dart';

class EventListScreen extends ConsumerWidget {
  const EventListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventListAsync = ref.watch(eventListProvider);
    final DateFormat dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            TixLogo(size: 36, iconOnly: true),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TIX',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  'Panel Panitia Event',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.primaryLightColor,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(eventListProvider.notifier).refresh(),
            tooltip: 'Muat Ulang Data',
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick Action Bar for Panitia
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceColor,
              border: Border(
                bottom: BorderSide(color: AppTheme.borderColor),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/purchase'),
                    icon: const Icon(Icons.point_of_sale_outlined, size: 17),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Catat Pembelian'),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/checkin'),
                    icon: const Icon(Icons.qr_code_scanner, size: 17),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Check-in'),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/reports'),
                    icon: const Icon(Icons.bar_chart_rounded, size: 17),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Laporan'),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main Event List Content
          Expanded(
            child: eventListAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
                      const SizedBox(height: 16),
                      Text(
                        'Gagal memuat daftar acara: $err',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => ref.read(eventListProvider.notifier).refresh(),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (events) {
                if (events.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.event_available_outlined,
                            size: 64,
                            color: AppTheme.primaryColor,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Belum Ada Acara',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tekan tombol + Tambah Acara untuk mulai mengelola acara dan kategori tiket.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(eventListProvider.notifier).refresh(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final isEarlyBirdActive = event.isEarlyBirdEligible(DateTime.now());

                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isEarlyBirdActive
                                ? AppTheme.primaryColor.withValues(alpha: 0.45)
                                : AppTheme.borderColor,
                          ),
                        ),
                        child: InkWell(
                          onTap: () => context.push('/events/${event.id}'),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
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
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: isEarlyBirdActive
                                            ? AppTheme.primaryColor.withValues(alpha: 0.16)
                                            : AppTheme.surfaceColor,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isEarlyBirdActive
                                              ? AppTheme.primaryColor
                                              : AppTheme.borderColor,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isEarlyBirdActive ? Icons.local_offer : Icons.schedule,
                                            size: 13,
                                            color: isEarlyBirdActive
                                                ? AppTheme.primaryLightColor
                                                : AppTheme.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isEarlyBirdActive ? 'Early Bird -20%' : 'Harga Normal',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: isEarlyBirdActive
                                                  ? AppTheme.primaryLightColor
                                                  : AppTheme.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_month, size: 16, color: AppTheme.primaryColor),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Tanggal Acara: ${dateFormat.format(event.eventDate)}',
                                      style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.timer_outlined, size: 16, color: AppTheme.primaryLightColor),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Batas Early Bird: ${dateFormat.format(event.earlyBirdDeadline)}',
                                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                                    ),
                                  ],
                                ),
                                if (event.location != null && event.location!.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.textSecondary),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          event.location!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const Divider(height: 22),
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
                                            final updatedEvent = await showDialog<EventModel>(
                                              context: context,
                                              builder: (_) => EventFormDialog(event: event),
                                            );
                                            if (updatedEvent != null) {
                                              await ref.read(eventListProvider.notifier).updateEvent(updatedEvent);
                                            }
                                          },
                                          icon: const Icon(Icons.edit_outlined, size: 17),
                                          label: const Text('Edit'),
                                        ),
                                        TextButton.icon(
                                          onPressed: () async {
                                            final confirm = await showDialog<bool>(
                                              context: context,
                                              builder: (_) => AlertDialog(
                                                title: const Text('Hapus Acara'),
                                                content: Text(
                                                  'Apakah Anda yakin ingin menghapus acara "${event.name}"? Riwayat transaksi dan tiket tetap tersimpan untuk laporan.',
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
                                              await ref.read(eventListProvider.notifier).deleteEvent(event.id);
                                            }
                                          },
                                          icon: const Icon(Icons.delete_outline, size: 17, color: AppTheme.errorColor),
                                          label: const Text('Hapus', style: TextStyle(color: AppTheme.errorColor)),
                                        ),
                                      ],
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: () => context.push('/purchase?eventId=${event.id}'),
                                      icon: const Icon(Icons.point_of_sale_outlined, size: 16),
                                      label: const Text('Catat Pembelian'),
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 38),
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final newEvent = await showDialog<EventModel>(
            context: context,
            builder: (_) => const EventFormDialog(),
          );
          if (newEvent != null) {
            await ref.read(eventListProvider.notifier).addEvent(newEvent);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text(
          'Tambah Acara',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
