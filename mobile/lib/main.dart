import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/afya_root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  runApp(
    ProviderScope(
      // A failed request is shown to the person with a Retry button. It is never repeated behind their back:
      // that could repeat a booking or a clinical record.
      retry: (retryCount, error) => null,
      child: const AfyaRoot(),
    ),
  );
}
