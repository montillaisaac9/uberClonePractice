import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/storage/hive_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive for local storage
  await Hive.initFlutter();
  
  // Open required Hive boxes
  await Hive.openBox<String>(HiveBoxes.settings);
  await Hive.openBox<String>(HiveBoxes.auth);
  
  // Initialize locale data for date formatting (Spanish)
  await initializeDateFormatting('es', null);

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}
