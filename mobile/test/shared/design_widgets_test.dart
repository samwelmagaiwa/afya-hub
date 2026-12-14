import 'package:afya_hub/l10n/app_localizations.dart';
import 'package:afya_hub/shared/design_system/afya_theme.dart';
import 'package:afya_hub/shared/widgets/common_widgets.dart';
import 'package:afya_hub/shared/widgets/design_widgets.dart';
import 'package:afya_hub/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {Size size = const Size(360, 640), double scale = 1.0}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAfyaTheme(),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('State views', () {
    testWidgets('the error view offers a retry that calls back, and shows no raw error text', (tester) async {
      var retries = 0;
      await pump(tester, ErrorView(error: StateError('secret internal detail'), onRetry: () => retries++));
      expect(find.textContaining('secret internal detail'), findsNothing);
      await tester.tap(find.text('Try again'));
      expect(retries, 1);
    });

    testWidgets('the error view without a retry shows no button', (tester) async {
      await pump(tester, ErrorView(error: StateError('x')));
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('the empty view shows its title and message and fits a small phone at large text', (tester) async {
      await pump(
        tester,
        const EmptyView(icon: Icons.event_busy_outlined, title: 'Nothing here', message: 'Come back later'),
        scale: 2.0,
      );
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Come back later'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('InlineMessage', () {
    testWidgets('each tone carries an icon so colour is not the only signal', (tester) async {
      for (final (tone, icon) in [
        (Tone.danger, Icons.error_outline),
        (Tone.success, Icons.check_circle_outline),
        (Tone.warning, Icons.warning_amber_rounded),
        (Tone.info, Icons.info_outline),
      ]) {
        await pump(tester, InlineMessage('Message', tone: tone));
        expect(find.byIcon(icon), findsOneWidget, reason: '$tone');
        expect(find.text('Message'), findsOneWidget);
      }
    });
  });

  group('Detail widgets', () {
    testWidgets('a header card and detail rows render as plain text, even when the value looks like markup', (
      tester,
    ) async {
      const hostile = '<b>Dr</b> <script>alert(1)</script>';
      await pump(
        tester,
        const SingleChildScrollView(
          child: Column(
            children: [
              GradientHeaderCard(title: hostile, subtitle: 'Mon 10:00'),
              SoftCard(
                child: DetailRow(icon: Icons.place_outlined, label: 'Address', value: hostile),
              ),
            ],
          ),
        ),
      );
      expect(find.text(hostile), findsNWidgets(2));
      expect(find.text('Address'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long title does not overflow the header card on a small phone at large text', (tester) async {
      await pump(
        tester,
        // Used inside a ListView on the real screens, so the card may grow as tall as its text needs.
        SingleChildScrollView(
          child: GradientHeaderCard(
            title:
                'A very long provider or facility name that has to wrap '
                'over several lines without overflowing the card',
            subtitle: 'Monday 12 January, 10:00 to 10:30',
            trailing: const Chip(label: Text('Confirmed')),
          ),
        ),
        scale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tappable soft card reports taps', (tester) async {
      var taps = 0;
      await pump(tester, SoftCard(onTap: () => taps++, child: const Text('Open')));
      await tester.tap(find.text('Open'));
      expect(taps, 1);
    });
  });
}
