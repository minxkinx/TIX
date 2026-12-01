import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/qr_code_helper.dart';
import '../providers/ticket_provider.dart';
import '../repositories/ticket_repository.dart';

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key});

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends ConsumerState<CheckInScreen> with WidgetsBindingObserver {
  final _manualCodeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late final MobileScannerController _scannerController;

  bool _isCameraActive = true;
  bool _isScanLocked = false;
  String? _lastScannedCode;
  DateTime? _lastScanTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      formats: const [BarcodeFormat.qrCode],
    );
    Future.microtask(() {
      if (mounted) {
        ref.read(checkInNotifierProvider.notifier).clearResult();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _manualCodeController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (!mounted) return;
    if (state == AppLifecycleState.resumed) {
      if (_isCameraActive) {
        _scannerController.start();
      }
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _scannerController.stop();
    }
  }

  Future<void> _handleCodeSubmission(String rawCode, {required bool fromScanner}) async {
    final normalized = QrCodeHelper.normalizeScannedCode(rawCode);
    if (normalized.isEmpty) return;

    final checkInState = ref.read(checkInNotifierProvider);
    if (checkInState.isLoading) return;

    if (fromScanner) {
      if (_isScanLocked) return;

      final now = DateTime.now();
      if (_lastScannedCode == normalized &&
          _lastScanTime != null &&
          now.difference(_lastScanTime!) < const Duration(seconds: 3)) {
        return;
      }

      setState(() {
        _isScanLocked = true;
        _lastScannedCode = normalized;
        _lastScanTime = now;
      });
    }

    try {
      await ref.read(checkInNotifierProvider.notifier).verifyAndCheckIn(normalized);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan saat check-in: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _onBarcodeDetect(BarcodeCapture capture) {
    if (_isScanLocked || !_isCameraActive) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue ?? barcode.displayValue;
      final normalized = QrCodeHelper.normalizeScannedCode(raw);
      if (normalized.isNotEmpty) {
        _handleCodeSubmission(normalized, fromScanner: true);
        break;
      }
    }
  }

  void _resetForNextVisitor() {
    setState(() {
      _isScanLocked = false;
      _manualCodeController.clear();
    });
    ref.read(checkInNotifierProvider.notifier).clearResult();
  }

  @override
  Widget build(BuildContext context) {
    final checkInAsync = ref.watch(checkInNotifierProvider);
    final isProcessing = checkInAsync.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Check-in Pengunjung'),
        actions: [
          if (_isCameraActive)
            IconButton(
              icon: ValueListenableBuilder(
                valueListenable: _scannerController,
                builder: (context, state, _) {
                  final isTorchOn = state.torchState == TorchState.on;
                  return Icon(
                    isTorchOn ? Icons.flash_on : Icons.flash_off,
                    color: isTorchOn ? AppTheme.earlyBirdColor : AppTheme.textPrimary,
                  );
                },
              ),
              tooltip: 'Nyalakan/Matikan Senter',
              onPressed: () => _scannerController.toggleTorch(),
            ),
          IconButton(
            icon: Icon(_isCameraActive ? Icons.videocam_off_outlined : Icons.videocam_outlined),
            tooltip: _isCameraActive ? 'Nonaktifkan Kamera' : 'Aktifkan Kamera',
            onPressed: () {
              setState(() {
                _isCameraActive = !_isCameraActive;
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Camera QR Scanner Section
            if (_isCameraActive) ...[
              Container(
                height: 260,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isScanLocked
                        ? AppTheme.secondaryColor
                        : AppTheme.primaryColor.withValues(alpha: 0.7),
                    width: 2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _scannerController,
                      onDetect: _onBarcodeDetect,
                      errorBuilder: (context, error, child) {
                        final errorName = error.errorCode.name.toLowerCase();
                        final isPermissionError = errorName.contains('permission');
                        final isUnsupported = errorName.contains('unsupported');

                        final title = isPermissionError
                            ? 'Izin Kamera Ditolak'
                            : isUnsupported
                                ? 'Perangkat Tidak Mendukung Kamera'
                                : 'Kamera Tidak Tersedia';

                        final message = isPermissionError
                            ? 'Akses izin kamera diperlukan untuk memindai QR Code tiket. Mohon berikan izin kamera.'
                            : isUnsupported
                                ? 'Perangkat ini tidak memiliki perangkat keras kamera yang didukung.'
                                : 'Gagal menginisialisasi kamera (${error.errorCode.name}). Silakan coba lagi atau gunakan input kode tiket manual di bawah.';

                        return Container(
                          color: AppTheme.surfaceColor,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isPermissionError ? Icons.camera_alt_outlined : Icons.no_photography_outlined,
                                size: 40,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                title,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                message,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                onPressed: () {
                                  _scannerController.start();
                                },
                                icon: const Icon(Icons.refresh, size: 16),
                                label: const Text('Coba Lagi'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(120, 36),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    // Scan Target Overlay
                    IgnorePointer(
                      child: Center(
                        child: Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: _isScanLocked
                                  ? AppTheme.secondaryColor
                                  : Colors.white.withValues(alpha: 0.85),
                              width: 2.5,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    // Scanner Locked Overlay
                    if (_isScanLocked)
                      Container(
                        color: Colors.black.withValues(alpha: 0.65),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.pause_circle_outline,
                                color: AppTheme.secondaryColor,
                                size: 40,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Pemindaian Dijeda',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                onPressed: _resetForNextVisitor,
                                icon: const Icon(Icons.qr_code_scanner, size: 18),
                                label: const Text('Scan Tiket Berikutnya'),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(200, 40),
                                  backgroundColor: AppTheme.secondaryColor,
                                  foregroundColor: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Arahkan kamera ke QR Code pada e-ticket pengunjung.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 20),
            ],

            // 2. Manual Code Input Card
            Card(
              color: AppTheme.surfaceColor,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.keyboard_alt_outlined, size: 18, color: AppTheme.secondaryColor),
                          SizedBox(width: 8),
                          Text(
                            'Input Kode Tiket Manual',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _manualCodeController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: 'Kode Tiket',
                          hintText: 'Contoh: TIX-EVT1-CAT1-ABC123',
                          prefixIcon: const Icon(Icons.confirmation_number_outlined),
                          suffixIcon: _manualCodeController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    setState(() => _manualCodeController.clear());
                                  },
                                )
                              : null,
                        ),
                        onChanged: (_) => setState(() {}),
                        onFieldSubmitted: (_) {
                          if (_formKey.currentState!.validate()) {
                            _handleCodeSubmission(_manualCodeController.text, fromScanner: false);
                          }
                        },
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Masukkan kode tiket terlebih dahulu';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: isProcessing
                            ? null
                            : () {
                                if (_formKey.currentState!.validate()) {
                                  _handleCodeSubmission(
                                    _manualCodeController.text,
                                    fromScanner: false,
                                  );
                                }
                              },
                        icon: isProcessing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified_user_outlined),
                        label: Text(isProcessing ? 'Memverifikasi...' : 'Verifikasi & Check-in'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 3. Check-in Verification Result Section
            checkInAsync.when(
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (err, _) => Card(
                color: AppTheme.errorColor.withValues(alpha: 0.15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppTheme.errorColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppTheme.errorColor, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Gagal memproses check-in: $err',
                          style: const TextStyle(color: AppTheme.errorColor),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              data: (result) {
                if (result == null) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.qr_code_scanner,
                            size: 40,
                            color: AppTheme.textSecondary,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Siap Memverifikasi Tiket',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pindai QR Code atau masukkan kode tiket secara manual untuk melakukan check-in.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return _CheckInResultCard(
                  result: result,
                  onReset: _resetForNextVisitor,
                  onViewTicket: result.ticket != null
                      ? () => context.push('/tickets/${result.ticket!.ticketCode}')
                      : null,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckInResultCard extends StatelessWidget {
  final CheckInResult result;
  final VoidCallback onReset;
  final VoidCallback? onViewTicket;

  const _CheckInResultCard({
    required this.result,
    required this.onReset,
    this.onViewTicket,
  });

  @override
  Widget build(BuildContext context) {
    final DateFormat dateTimeFormat = DateFormat('dd MMM yyyy, HH:mm:ss', 'id_ID');

    final Color accentColor;
    final IconData icon;
    final String headline;

    switch (result.status) {
      case CheckInStatus.success:
        accentColor = AppTheme.successColor;
        icon = Icons.check_circle;
        headline = 'Tiket Valid & Berhasil Check-in';
      case CheckInStatus.alreadyCheckedIn:
        accentColor = AppTheme.earlyBirdColor;
        icon = Icons.warning_amber_rounded;
        headline = 'Tiket Sudah Pernah Check-in';
      case CheckInStatus.notFound:
        accentColor = AppTheme.errorColor;
        icon = Icons.cancel;
        headline = 'Kode Tiket Tidak Ditemukan';
      case CheckInStatus.invalidInput:
        accentColor = AppTheme.errorColor;
        icon = Icons.error_outline;
        headline = 'Kode Tiket Tidak Valid';
    }

    final ticket = result.ticket;

    return Card(
      color: accentColor.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accentColor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        result.message,
                        style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (ticket != null) ...[
              const Divider(height: 24),
              _DetailRow(label: 'Kode Tiket', value: ticket.ticketCode, isMonospace: true),
              const SizedBox(height: 6),
              _DetailRow(label: 'Acara', value: ticket.eventNameSnapshot),
              const SizedBox(height: 6),
              _DetailRow(label: 'Kategori', value: ticket.categoryNameSnapshot),
              const SizedBox(height: 6),
              _DetailRow(label: 'Pembeli', value: ticket.buyerName),
              const SizedBox(height: 6),
              _DetailRow(label: 'Nomor HP', value: ticket.buyerPhone),
              if (ticket.checkedInAt != null) ...[
                const SizedBox(height: 6),
                _DetailRow(
                  label: 'Waktu Check-in',
                  value: dateTimeFormat.format(ticket.checkedInAt!),
                  valueColor: accentColor,
                ),
              ],
            ] else if (result.searchedCode.isNotEmpty) ...[
              const Divider(height: 24),
              _DetailRow(
                label: 'Kode Dicari',
                value: result.searchedCode,
                isMonospace: true,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                if (onViewTicket != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onViewTicket,
                      icon: const Icon(Icons.qr_code_2, size: 18),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Detail Tiket'),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimary,
                        side: const BorderSide(color: AppTheme.borderColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onReset,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Cek Berikutnya'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: result.status == CheckInStatus.alreadyCheckedIn
                          ? AppTheme.onPrimaryColor
                          : Colors.white,
                      minimumSize: const Size.fromHeight(44),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isMonospace;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isMonospace = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 115,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFamily: isMonospace ? 'monospace' : null,
              color: valueColor ?? AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
