import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../models/sales_report_model.dart';
import '../providers/sales_report_provider.dart';

class SalesReportScreen extends ConsumerStatefulWidget {
  const SalesReportScreen({super.key});

  @override
  ConsumerState<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends ConsumerState<SalesReportScreen> {
  String? _selectedEventId;

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final DateFormat _dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

  Future<void> _refreshReports() async {
    ref.invalidate(salesReportsProvider(null));
    if (_selectedEventId != null) {
      ref.invalidate(salesReportsProvider(_selectedEventId));
    }
    await ref.read(salesReportsProvider(_selectedEventId).future);
  }

  @override
  Widget build(BuildContext context) {
    final allReportsAsync = ref.watch(salesReportsProvider(null));
    final displayedReportsAsync = ref.watch(salesReportsProvider(_selectedEventId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Laporan',
            onPressed: _refreshReports,
          ),
        ],
      ),
      body: displayedReportsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
                const SizedBox(height: 16),
                Text(
                  'Gagal memuat laporan penjualan: $err',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _refreshReports,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (reports) {
          final allEventsForFilter = allReportsAsync.valueOrNull ?? reports;

          if (allEventsForFilter.isEmpty && reports.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.bar_chart_outlined,
                      size: 64,
                      color: AppTheme.textSecondary,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Belum Ada Data Laporan',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Buat acara dan lakukan transaksi penjualan tiket untuk melihat laporan pendapatan di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }

          final validFilterValue = allEventsForFilter.any((e) => e.eventId == _selectedEventId)
              ? _selectedEventId
              : null;

          final totalRevenueAll = reports.fold<int>(0, (sum, r) => sum + r.totalRevenue);
          final totalSoldAll = reports.fold<int>(0, (sum, r) => sum + r.totalTicketsSold);
          final totalRemainingAll = reports.fold<int>(0, (sum, r) => sum + r.totalRemainingQuota);

          return RefreshIndicator(
            onRefresh: _refreshReports,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Event Filter Dropdown
                DropdownButtonFormField<String?>(
                  initialValue: validFilterValue,
                  decoration: const InputDecoration(
                    labelText: 'Filter Berdasarkan Acara',
                    prefixIcon: Icon(Icons.filter_list),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Semua Acara'),
                    ),
                    ...allEventsForFilter.map(
                      (r) => DropdownMenuItem<String?>(
                        value: r.eventId,
                        child: Text(
                          r.isDeleted ? '${r.eventName} (Dihapus)' : r.eventName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedEventId = val;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Overall Summary Banner when showing multiple events
                if (validFilterValue == null && reports.length > 1) ...[
                  Card(
                    color: AppTheme.surfaceColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: AppTheme.primaryColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'RINGKASAN SELURUH ACARA',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                              color: AppTheme.secondaryColor,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _SummaryStat(
                                  label: 'Total Pendapatan',
                                  value: _currencyFormat.format(totalRevenueAll),
                                  valueColor: AppTheme.secondaryColor,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SummaryStat(
                                  label: 'Total Terjual',
                                  value: '$totalSoldAll Tiket',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SummaryStat(
                                  label: 'Total Sisa Kuota',
                                  value: '$totalRemainingAll Tiket',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Per-Event Report Cards
                ...reports.map(
                  (report) => _EventReportCard(
                    report: report,
                    currencyFormat: _currencyFormat,
                    dateFormat: _dateFormat,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EventReportCard extends StatelessWidget {
  final EventSalesReport report;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;

  const _EventReportCard({
    required this.report,
    required this.currencyFormat,
    required this.dateFormat,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: AppTheme.surfaceColor,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              report.eventName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (report.isDeleted)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.errorColor.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Dihapus',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.errorColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tanggal Acara: ${dateFormat.format(report.eventDate)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Key Metrics Grid
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryStat(
                          label: 'Total Pendapatan Aktual',
                          value: currencyFormat.format(report.totalRevenue),
                          valueColor: AppTheme.secondaryColor,
                          isLarge: true,
                        ),
                      ),
                    ],
                  ),
                  if (report.totalDiscount > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Subtotal: ${currencyFormat.format(report.totalSubtotal)}  •  Diskon Early Bird: -${currencyFormat.format(report.totalDiscount)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.earlyBirdColor,
                      ),
                    ),
                  ],
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryStat(
                          label: 'Tiket Terjual',
                          value: '${report.totalTicketsSold}',
                        ),
                      ),
                      Expanded(
                        child: _SummaryStat(
                          label: 'Sisa Kuota',
                          value: '${report.totalRemainingQuota}',
                        ),
                      ),
                      Expanded(
                        child: _SummaryStat(
                          label: 'Sudah Check-in',
                          value: '${report.totalCheckedIn}/${report.totalTicketsSold}',
                          valueColor: AppTheme.successColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Category Breakdown
            const Text(
              'Rincian Per Kategori',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (report.categories.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada kategori tiket pada acara ini.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
              )
            else
              ...report.categories.map(
                (cat) => _CategoryReportItem(
                  category: cat,
                  currencyFormat: currencyFormat,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryReportItem extends StatelessWidget {
  final CategorySalesReport category;
  final NumberFormat currencyFormat;

  const _CategoryReportItem({
    required this.category,
    required this.currencyFormat,
  });

  @override
  Widget build(BuildContext context) {
    final progress = category.totalQuota > 0
        ? (category.soldCount / category.totalQuota).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        category.categoryName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (category.isDeleted) ...[
                      const SizedBox(width: 6),
                      const Text(
                        '(Dihapus)',
                        style: TextStyle(fontSize: 11, color: AppTheme.errorColor),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                currencyFormat.format(category.actualRevenue),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppTheme.secondaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'Terjual: ${category.soldCount}',
                style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
              ),
              const SizedBox(width: 12),
              Text(
                'Sisa Kuota: ${category.remainingQuota}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: category.remainingQuota == 0
                      ? AppTheme.errorColor
                      : AppTheme.successColor,
                ),
              ),
              const Spacer(),
              Text(
                'Kuota: ${category.totalQuota}',
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ),
          if (category.totalDiscount > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Termasuk diskon Early Bird: -${currencyFormat.format(category.totalDiscount)}',
              style: const TextStyle(fontSize: 11, color: AppTheme.earlyBirdColor),
            ),
          ],
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppTheme.borderColor,
              color: category.remainingQuota == 0
                  ? AppTheme.errorColor
                  : AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isLarge;

  const _SummaryStat({
    required this.label,
    required this.value,
    this.valueColor,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: isLarge ? 20 : 15,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
