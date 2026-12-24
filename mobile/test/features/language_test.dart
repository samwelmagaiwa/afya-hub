import 'package:afya_hub/app/afya_root.dart';
import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/core/security/session.dart';
import 'package:afya_hub/core/storage/language_store.dart';
import 'package:afya_hub/features/common/authentication/presentation/onboarding_screen.dart';
import 'package:afya_hub/features/common/authentication/presentation/sign_in_screen.dart';
import 'package:afya_hub/shared/widgets/language_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../support/fake_backend.dart';
import '../support/fake_session.dart';

class MemoryLanguageStore implements LanguageStore {
  MemoryLanguageStore([this.saved]);

  String? saved;
  bool failReads = false;
  bool failWrites = false;

  @override
  Future<String?> read() async {
    if (failReads) throw StateError('unreadable');
    return saved;
  }

  @override
  Future<void> write(String code) async {
    if (failWrites) throw StateError('read-only');
    saved = code;
  }
}

void main() {
  Future<void> pumpRoot(WidgetTester tester, MemoryLanguageStore store, {Locale device = const Locale('sw')}) async {
    await initializeDateFormatting();
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = device;
    tester.platformDispatcher.localesTestValue = [device];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        retry: (count, error) => null,
        overrides: [
          appConfigProvider.overrideWithValue(testConfig),
          sessionManagerProvider.overrideWithValue(SessionManager(gateway: FakeGateway(), store: MemoryStore())),
          apiClientProvider.overrideWithValue(FakeBackend().apiClient()),
          languageStoreProvider.overrideWithValue(store),
        ],
        child: const AfyaRoot(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a first launch with no saved choice follows an English device and offers the switch', (tester) async {
    await pumpRoot(tester, MemoryLanguageStore(), device: const Locale('en'));
    expect(find.text('Get started'), findsOneWidget);
    expect(find.byType(LanguageSwitch), findsOneWidget);
  });

  testWidgets('an unsupported device language falls back to Swahili', (tester) async {
    await pumpRoot(tester, MemoryLanguageStore(), device: const Locale('fr'));
    expect(find.text('Anza'), findsOneWidget);
  });

  testWidgets('choosing English on the welcome screen switches the whole screen and is saved', (tester) async {
    final store = MemoryLanguageStore();
    await pumpRoot(tester, store);
    expect(find.text('Anza'), findsOneWidget);
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Anza'), findsNothing);
    expect(store.saved, 'en');
    await tester.tap(find.text('SW'));
    await tester.pumpAndSettle();
    expect(find.text('Anza'), findsOneWidget);
    expect(store.saved, 'sw');
  });

  testWidgets('a saved choice is applied when the app starts, over the device language', (tester) async {
    await pumpRoot(tester, MemoryLanguageStore('en'), device: const Locale('sw'));
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('a saved value that is not a supported language is ignored', (tester) async {
    await pumpRoot(tester, MemoryLanguageStore('xx'), device: const Locale('en'));
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('storage that cannot be read or written never stops the language from changing', (tester) async {
    final store = MemoryLanguageStore()
      ..failReads = true
      ..failWrites = true;
    await pumpRoot(tester, store);
    expect(find.text('Anza'), findsOneWidget);
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the choice carries to sign-in and onboarding, which have the switch too', (tester) async {
    await pumpRoot(tester, MemoryLanguageStore());
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('REQUEST OTP'), findsOneWidget);
    expect(find.byType(LanguageSwitch), findsOneWidget);
    await tester.tap(find.text('SW'));
    await tester.pumpAndSettle();
    expect(find.text('OMBA OTP'), findsOneWidget);
    Navigator.of(tester.element(find.byType(SignInScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jifunze zaidi'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(LanguageSwitch), findsOneWidget);
  });

  testWidgets('the switch tells screen readers each language by its own name and which one is selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpRoot(tester, MemoryLanguageStore());
    expect(
      tester.getSemantics(find.text('SW')),
      matchesSemantics(
        label: 'Kiswahili',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
        hasSelectedState: true,
        isEnabled: false,
        hasEnabledState: false,
        isFocusable: false,
      ),
    );
    handle.dispose();
  });
}
