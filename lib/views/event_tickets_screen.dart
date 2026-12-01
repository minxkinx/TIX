import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../providers/event_provider.dart';
import '../providers/ticket_provider.dart';

class EventTicketsScreen extends ConsumerStatefulWidget {
  final String eventId;

  const EventTicketsScreen({
    super.key,
    required this.eventId,
  });

  @override
  ConsumerState<EventTicketsScreen> createState() => _EventTicketsScreenState();
}

class _EventTicketsScreenState extends ConsumerState<EventTicketsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));
    final ticketsAsync = ref.watch(eventTicketsProvider(widget.eventId));

    return Scaffold(
      appBar: AppBar(
        title: Text(eventAsync.valueOrNull?.name ?? 'Daftar Tiket'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
            onPressed: () => ref.invalidate(eventTicketsProvider(widget.eventId)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari kode tiket, nama, atau nomor HP...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (val) => setState(() => _query = val.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: ticketsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
                      const SizedBox(height: 16),
                      Text('Gagal memuat daftar tiket: $err', textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(eventTicketsProvider(widget.eventId)),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (tickets) {
                if (tickets.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.confirmation_number_outlined,
                            size: 64,
                            color: AppTheme.textSecondary,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Belum Ada Tiket Terjual',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tiket yang dibeli untuk acara ini akan muncul di sini beserta QR Code-nya.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final filtered = _query.isEmpty
                    ? tickets
                    : tickets.where((t) {
                        return t.ticketCode.toLowerCase().contains(_query) ||
                            t.buyerName.toLowerCase().contains(_query) ||
                            t.buyerPhone.toLowerCase().contains(_query) ||
                            t.categoryNameSnapshot.toLowerCase().contains(_query);
                      }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      'Tidak ada tiket yang cocok dengan pencarian.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(eventTicketsProvider(widget.eventId));
                    await ref.read(eventTicketsProvider(widget.eventId).future);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final ticket = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          onTap: () => context.push('/tickets/${ticket.ticketCode}'),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: ticket.isCheckedIn
                                    ? AppTheme.successColor
                                    : AppTheme.primaryColor,
                              ),
                            ),
                            child: Icon(
                              Icons.qr_code_2,
                              color: ticket.isCheckedIn
                                  ? AppTheme.successColor
                                  : AppTheme.primaryColor,
                            ),
                          ),
                          title: Text(
                            ticket.ticketCode,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text('${ticket.buyerName} (${ticket.buyerPhone})'),
                              const SizedBox(height: 2),
                              Text(
                                'Kategori: ${ticket.categoryNameSnapshot}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.secondaryColor,
                                ),
                              ),
                            ],
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: ticket.isCheckedIn
                                  ? AppTheme.successColor.withValues(alpha: 0.18)
                                  : AppTheme.surfaceColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: ticket.isCheckedIn
                                    ? AppTheme.successColor
                                    : AppTheme.borderColor,
                              ),
                            ),
                            child: Text(
                              ticket.isCheckedIn ? 'Checked-in' : 'Aktif',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: ticket.isCheckedIn
                                    ? AppTheme.successColor
                                    : AppTheme.textSecondary,
                              ),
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
    );
  }
}
