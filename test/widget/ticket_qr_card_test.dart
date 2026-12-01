import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tix/models/ticket_model.dart';
import 'package:tix/views/widgets/ticket_qr_card.dart';

void main() {
  testWidgets('TicketQrCard displays QR code, event, category, ticket code, and buyer info',
      (WidgetTester tester) async {
    await initializeDateFormatting('id_ID', null);

    final ticket = TicketModel(
      id: 'tix-1',
      transactionId: 'trx-1',
      eventId: 'evt-1',
      categoryId: 'cat-1',
      ticketCode: 'TIX-EVT1-CAT1-XY9876',
      buyerName: 'I Nyoman Prema Duta',
      buyerPhone: '081234567890',
      eventNameSnapshot: 'Konser Musik Nusantara',
      categoryNameSnapshot: 'VIP',
      isCheckedIn: false,
      createdAt: DateTime(2026, 4, 15, 10, 30),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TicketQrCard(ticket: ticket),
          ),
        ),
      ),
    );

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Konser Musik Nusantara'), findsOneWidget);
    expect(find.text('Kategori: VIP'), findsOneWidget);
    expect(find.text('TIX-EVT1-CAT1-XY9876'), findsOneWidget);
    expect(find.text('I Nyoman Prema Duta'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
    expect(find.text('Belum Check-in'), findsOneWidget);
  });
}
