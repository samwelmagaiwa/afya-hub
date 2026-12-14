// A development preview of the app with invented sample data, to look at the screens on an emulator or in a browser
// without a backend. The mock data now lives in lib/dev (see mock_backend.dart); this entry point only starts it:
//
//     flutter run -d <device> -t tool/ui_preview/main.dart
//     (add --dart-define=PREVIEW_SIGNED_OUT=true to start at the welcome screen, MOCK_ROLE=professional for the
//     provider area)
//
// `flutter run --dart-define=USE_MOCK_DATA=true` does the same from the normal entry point.
import 'package:afya_hub/dev/mock_app.dart';
import 'package:afya_hub/dev/mock_backend.dart';

Future<void> main() => runMockApp(
  signedOut: const bool.fromEnvironment('PREVIEW_SIGNED_OUT'),
  role: mockRoleFromEnvironment(),
);
