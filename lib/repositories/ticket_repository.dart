import '../core/database/database_helper.dart';
import '../core/utils/qr_code_helper.dart';
import '../models/ticket_model.dart';

enum CheckInStatus {
  success,
  alreadyCheckedIn,
  notFound,
  invalidInput,
}

class CheckInResult {
  final CheckInStatus status;
  final String message;
  final TicketModel? ticket;
  final String searchedCode;

  const CheckInResult({
    required this.status,
    required this.message,
    required this.searchedCode,
    this.ticket,
  });
}

class TicketRepository {
  final DatabaseHelper _dbHelper;

  TicketRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<TicketModel?> getTicketByCode(String ticketCode) async {
    final normalizedCode = QrCodeHelper.normalizeScannedCode(ticketCode);
    if (normalizedCode.isEmpty) return null;

    final db = await _dbHelper.database;
    final maps = await db.query(
      'tickets',
      where: 'UPPER(ticket_code) = ?',
      whereArgs: [normalizedCode],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return TicketModel.fromMap(maps.first);
  }

  Future<List<TicketModel>> getTicketsByEvent(String eventId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'tickets',
      where: 'event_id = ?',
      whereArgs: [eventId],
      orderBy: 'created_at DESC, ticket_code ASC',
    );
    return maps.map((map) => TicketModel.fromMap(map)).toList();
  }

  /// Atomically validates and performs check-in for a ticket inside a SQLite transaction.
  /// Guarantees each ticket can only be checked in once (`WHERE id = ? AND is_checked_in = 0`).
  Future<CheckInResult> checkInTicket(
    String rawTicketCode, {
    DateTime? checkInTime,
  }) async {
    final normalizedCode = QrCodeHelper.normalizeScannedCode(rawTicketCode);
    if (normalizedCode.isEmpty) {
      return const CheckInResult(
        status: CheckInStatus.invalidInput,
        message: 'Kode tiket tidak boleh kosong.',
        searchedCode: '',
      );
    }

    final db = await _dbHelper.database;

    return await db.transaction((txn) async {
      final maps = await txn.query(
        'tickets',
        where: 'UPPER(ticket_code) = ?',
        whereArgs: [normalizedCode],
        limit: 1,
      );

      if (maps.isEmpty) {
        return CheckInResult(
          status: CheckInStatus.notFound,
          message: 'Kode tiket "$normalizedCode" tidak ditemukan.',
          searchedCode: normalizedCode,
        );
      }

      final existingTicket = TicketModel.fromMap(maps.first);
      final now = checkInTime ?? DateTime.now();

      final updatedRows = await txn.update(
        'tickets',
        {
          'is_checked_in': 1,
          'checked_in_at': now.toIso8601String(),
        },
        where: 'id = ? AND is_checked_in = 0',
        whereArgs: [existingTicket.id],
      );

      if (updatedRows == 1) {
        final checkedInTicket = existingTicket.copyWith(
          isCheckedIn: true,
          checkedInAt: now,
        );
        return CheckInResult(
          status: CheckInStatus.success,
          message: 'Tiket valid! Check-in berhasil.',
          ticket: checkedInTicket,
          searchedCode: normalizedCode,
        );
      }

      // Re-read the latest ticket row in case another concurrent check-in just completed.
      final latestMaps = await txn.query(
        'tickets',
        where: 'id = ?',
        whereArgs: [existingTicket.id],
        limit: 1,
      );
      final latestTicket =
          latestMaps.isNotEmpty ? TicketModel.fromMap(latestMaps.first) : existingTicket;

      return CheckInResult(
        status: CheckInStatus.alreadyCheckedIn,
        message: 'Tiket sudah pernah check-in sebelumnya.',
        ticket: latestTicket,
        searchedCode: normalizedCode,
      );
    });
  }
}
