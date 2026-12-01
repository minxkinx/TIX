import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/database/database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Indonesian Locale Date Formatting
  await initializeDateFormatting('id_ID', null);

  // Ensure Database is initialized on app startup
  await DatabaseHelper.instance.database;

  runApp(
    const ProviderScope(
      child: TixApp(),
    ),
  );
}
