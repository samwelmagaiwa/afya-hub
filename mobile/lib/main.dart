import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/afya_root.dart';
import 'dev/mock_app.dart';
import 'dev/mock_backend.dart';

Future<void> main() async {
  // Development only: `--dart-define=USE_MOCK_DATA=true` runs the app on invented in-memory data with no backend.
  // [kUseMockData] is a compile-time constant that is false in release builds, so this branch is removed from them.
  if (kUseMockData) {
    await runMockApp(
      signedOut: const bool.fromEnvironment('MOCK_SIGNED_OUT'),
      role: mockRoleFromEnvironment(),
    );
    return;
  }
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
