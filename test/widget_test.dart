import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tix/app.dart';

void main() {
  testWidgets('TixApp smoke test', (WidgetTester tester) async {
    await initializeDateFormatting('id_ID', null);

    await tester.pumpWidget(
      const ProviderScope(
        child: TixApp(),
      ),
    );
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
