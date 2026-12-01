import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/phone_formatter.dart';
import '../models/event_model.dart';
import '../models/ticket_category_model.dart';
import '../providers/event_provider.dart';
import '../providers/purchase_provider.dart';
import '../providers/ticket_category_provider.dart';
import '../repositories/purchase_repository.dart';
import 'widgets/ticket_qr_card.dart';

class PurchaseScreen extends ConsumerStatefulWidget {
  final String? initialEventId;
  final String? initialCategoryId;

  const PurchaseScreen({
    super.key,
    this.initialEventId,
    this.initialCategoryId,
  });

  @override
  ConsumerState<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends ConsumerState<PurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  String? _selectedEventId;
  String? _selectedCategoryId;
  int _ticketCount = 1;

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.initialEventId;
    _selectedCategoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submitPurchase(
    EventModel event,
    TicketCategoryModel category,
    int remainingQuota,
    int alreadyBoughtCount,
  ) async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (_ticketCount > remainingQuota) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sisa kuota hanya $remainingQuota tiket. Tidak dapat mencatat $_ticketCount tiket.',
          ),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (alreadyBoughtCount + _ticketCount > 4) {
      final avail = 4 - alreadyBoughtCount;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Batas 4 tiket per nomor HP terlampaui. Sisa kuota nomor HP ini: ${avail < 0 ? 0 : avail} tiket.',
          ),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    try {
      final result = await ref.read(purchaseNotifierProvider.notifier).submitPurchase(
        eventId: event.id,
        categoryId: category.id,
        buyerName: name,
        buyerPhone: phone,
        requestedCount: _ticketCount,
      );

      if (result != null && mounted) {
        _showSuccessDialog(result, event);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pencatatan Gagal: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showSuccessDialog(PurchaseResult result, EventModel event) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppTheme.successColor, size: 28),
            SizedBox(width: 10),
            Expanded(child: Text('Transaksi Berhasil Dicatat')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Pembeli: ${result.transaction.buyerName}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text('Acara: ${result.transaction.eventNameSnapshot}'),
              Text('Kategori: ${result.transaction.categoryNameSnapshot}'),
              Text('Nomor HP: ${result.transaction.buyerPhone}'),
              Text('Jumlah Tiket: ${result.transaction.ticketCount}'),
              if (result.transaction.isEarlyBird) ...[
                const SizedBox(height: 4),
                Text(
                  'Diskon Early Bird 20%: -${_currencyFormat.format(result.transaction.discountAmount)}',
                  style: const TextStyle(
                    color: AppTheme.primaryLightColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                'Total Dibayar: ${_currencyFormat.format(result.transaction.totalPrice)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppTheme.primaryLightColor,
                ),
              ),
              const Divider(height: 24),
              const Text(
                'Kode Tiket Terbit (Ketuk untuk QR Code):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              ...result.tickets.map(
                (tix) => InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (dialogCtx) => Dialog(
                        backgroundColor: Colors.transparent,
                        insetPadding: const EdgeInsets.all(16),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TicketQrCard(
                                ticket: tix,
                                eventDate: event.eventDate,
                                eventLocation: event.location,
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => Navigator.of(dialogCtx).pop(),
                                  child: const Text('Tutup'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.qr_code_2, size: 18, color: AppTheme.primaryLightColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tix.ticketCode,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const Text(
                          'Lihat QR',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.primaryLightColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go('/events');
              },
              child: const Text('Selesai & Kembali ke Dashboard'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(eventListProvider);
    final purchaseState = ref.watch(purchaseNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catat Pembelian Tiket'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Select Event Dropdown
              const Text(
                '1. Pilih Acara',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 8),
              eventsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (err, _) => Text(
                  'Gagal memuat acara: $err',
                  style: const TextStyle(color: AppTheme.errorColor),
                ),
                data: (events) {
                  if (events.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text('Belum ada acara aktif. Harap buat acara terlebih dahulu di Dashboard.'),
                      ),
                    );
                  }

                  final hasValidEvent =
                      _selectedEventId != null && events.any((e) => e.id == _selectedEventId);
                  if (!hasValidEvent && events.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _selectedEventId != events.first.id) {
                        setState(() {
                          _selectedEventId = events.first.id;
                          _selectedCategoryId = null;
                        });
                      }
                    });
                  }

                  final dropdownEventValue = hasValidEvent ? _selectedEventId : events.first.id;

                  return DropdownButtonFormField<String>(
                    initialValue: dropdownEventValue,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.festival_outlined),
                    ),
                    items: events.map((evt) {
                      return DropdownMenuItem(
                        value: evt.id,
                        child: Text(evt.name, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedEventId = val;
                        _selectedCategoryId = null;
                      });
                    },
                    validator: (val) => val == null ? 'Pilih acara' : null,
                  );
                },
              ),
              const SizedBox(height: 20),

              // 2. Select Category Dropdown
              if (_selectedEventId != null) ...[
                const Text(
                  '2. Pilih Kategori Tiket',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Consumer(
                  builder: (context, ref, _) {
                    final categoriesAsync = ref.watch(eventCategoriesProvider(_selectedEventId!));

                    return categoriesAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (err, _) => Text(
                        'Gagal memuat kategori: $err',
                        style: const TextStyle(color: AppTheme.errorColor),
                      ),
                      data: (categories) {
                        if (categories.isEmpty) {
                          return const Card(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text('Acara ini belum memiliki kategori tiket. Tambahkan kategori di halaman Detail Acara.'),
                            ),
                          );
                        }

                        final hasValidCategory = _selectedCategoryId != null &&
                            categories.any((c) => c.id == _selectedCategoryId);
                        if (!hasValidCategory && categories.isNotEmpty) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && _selectedCategoryId != categories.first.id) {
                              setState(() {
                                _selectedCategoryId = categories.first.id;
                              });
                            }
                          });
                        }

                        final selectedCategory = categories.firstWhere(
                          (c) => c.id == _selectedCategoryId,
                          orElse: () => categories.first,
                        );

                        return DropdownButtonFormField<String>(
                          initialValue: selectedCategory.id,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: categories.map((cat) {
                            return DropdownMenuItem(
                              value: cat.id,
                              child: Text(
                                '${cat.name} (${_currencyFormat.format(cat.price)})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedCategoryId = val;
                            });
                          },
                          validator: (val) => val == null ? 'Pilih kategori' : null,
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 20),
              ],

              // 3. Buyer Details Form
              const Text(
                '3. Data Pembeli',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap Pembeli *',
                  hintText: 'Misal: Budi Santoso',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama pembeli wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor HP Pembeli *',
                  hintText: 'Misal: 081234567890 atau +6281234567890',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                onChanged: (_) => setState(() {}),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nomor HP wajib diisi';
                  }
                  final norm = PhoneFormatter.normalize(val);
                  if (norm.length < 9) {
                    return 'Nomor HP tidak valid (minimal 9 digit)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // 4. Quantity Selector
              const Text(
                '4. Jumlah Tiket',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 8),
              Row(
                children: [1, 2, 3, 4].map((count) {
                  final isSelected = _ticketCount == count;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3.0),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(
                            '$count Tiket',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? AppTheme.onPrimaryColor : AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppTheme.primaryColor,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _ticketCount = count;
                            });
                          }
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // 5. Real-time Calculation & Limit Warning Widget
              if (_selectedEventId != null && _selectedCategoryId != null) ...[
                Consumer(
                  builder: (context, ref, _) {
                    final eventAsync = ref.watch(eventDetailProvider(_selectedEventId!));
                    final categoryAsync = ref.watch(categorySoldCountProvider(_selectedCategoryId!));
                    final categoriesAsync = ref.watch(eventCategoriesProvider(_selectedEventId!));
                    final phoneInput = _phoneController.text.trim();
                    final normalizedPhone = PhoneFormatter.normalize(phoneInput);

                    final boughtCountAsync = ref.watch(
                      phoneBoughtCountProvider((phone: normalizedPhone, eventId: _selectedEventId!)),
                    );

                    return eventAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (err, _) => Text('Error: $err'),
                      data: (event) {
                        if (event == null) return const SizedBox.shrink();

                        final categories = categoriesAsync.value ?? [];
                        final category = categories.firstWhere(
                          (c) => c.id == _selectedCategoryId,
                          orElse: () => TicketCategoryModel(
                            id: '',
                            eventId: '',
                            name: '',
                            price: 0,
                            quota: 0,
                            createdAt: DateTime.now(),
                          ),
                        );

                        if (category.id.isEmpty) return const SizedBox.shrink();

                        final soldCount = categoryAsync.value ?? 0;
                        final remainingQuota = category.quota - soldCount;
                        final remainingQuotaSafe = remainingQuota < 0 ? 0 : remainingQuota;
                        final alreadyBought = boughtCountAsync.value ?? 0;

                        final isEarlyBird = event.isEarlyBirdEligible(DateTime.now());
                        final unitPrice = category.price;
                        final subtotal = unitPrice * _ticketCount;
                        final discount = isEarlyBird ? (subtotal * 0.20).round() : 0;
                        final totalPrice = subtotal - discount;

                        final isQuotaInsufficient = _ticketCount > remainingQuotaSafe;
                        final isLimitExceeded = (alreadyBought + _ticketCount) > 4;

                        return Card(
                          color: AppTheme.surfaceColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: AppTheme.primaryColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(18.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Rincian Transaksi',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const Divider(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Harga Satuan (${category.name}):',
                                        style: const TextStyle(color: AppTheme.textSecondary),
                                      ),
                                    ),
                                    Text(_currencyFormat.format(unitPrice)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      'Subtotal ($_ticketCount Tiket):',
                                      style: const TextStyle(color: AppTheme.textSecondary),
                                    ),
                                    const Spacer(),
                                    Text(_currencyFormat.format(subtotal)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Row(
                                      children: [
                                        const Text(
                                          'Diskon Early Bird:',
                                          style: TextStyle(color: AppTheme.textSecondary),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isEarlyBird
                                                ? AppTheme.primaryColor.withValues(alpha: 0.18)
                                                : AppTheme.cardColor,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            isEarlyBird ? '20%' : '0%',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: isEarlyBird
                                                  ? AppTheme.primaryLightColor
                                                  : AppTheme.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    Text(
                                      isEarlyBird ? '-${_currencyFormat.format(discount)}' : 'Rp 0',
                                      style: TextStyle(
                                        color: isEarlyBird
                                            ? AppTheme.primaryLightColor
                                            : AppTheme.textSecondary,
                                        fontWeight: isEarlyBird ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),
                                Row(
                                  children: [
                                    const Text(
                                      'Total Bayar:',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _currencyFormat.format(totalPrice),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                        color: AppTheme.primaryLightColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Phone Cumulative Limit Info Banner
                                if (normalizedPhone.length >= 9) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isLimitExceeded
                                          ? AppTheme.errorColor.withValues(alpha: 0.14)
                                          : AppTheme.cardColor,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isLimitExceeded
                                            ? AppTheme.errorColor
                                            : AppTheme.borderColor,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isLimitExceeded ? Icons.error_outline : Icons.info_outline,
                                          color: isLimitExceeded
                                              ? AppTheme.errorColor
                                              : AppTheme.primaryLightColor,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Riwayat No HP ($normalizedPhone): $alreadyBought/4 tiket tercatat di acara ini',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (isLimitExceeded)
                                                Text(
                                                  'Ditolak: Menambah $_ticketCount tiket membuat total menjadi ${alreadyBought + _ticketCount} (> 4 tiket).',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppTheme.errorColor,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],

                                // Quota Insufficient Warning Banner
                                if (isQuotaInsufficient) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppTheme.errorColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppTheme.errorColor),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.inventory_2_outlined,
                                          color: AppTheme.errorColor,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Ditolak: Sisa kuota kategori ($remainingQuotaSafe tiket) kurang dari jumlah tiket ($_ticketCount).',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.errorColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],

                                // Submit Button
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: (purchaseState.isLoading || isQuotaInsufficient || isLimitExceeded)
                                        ? null
                                        : () => _submitPurchase(
                                              event,
                                              category,
                                              remainingQuotaSafe,
                                              alreadyBought,
                                            ),
                                    child: purchaseState.isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppTheme.onPrimaryColor,
                                            ),
                                          )
                                        : Text(
                                            'Simpan & Terbitkan Tiket (${_currencyFormat.format(totalPrice)})',
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
