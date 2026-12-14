import 'package:afya_hub/features/patient/more/presentation/more_screen.dart';
import 'package:afya_hub/features/patient/more/presentation/preview_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

void main() {
  final previews = <String, Widget>{
    'health survey': const HealthSurveyPreview(),
    'health summary': const HealthSummaryPreview(),
    'lab results': const LabResultsPreview(),
    'medication record': const MedicationRecordPreview(),
    'prescriptions': const PrescriptionsPreview(),
    'telehealth': const TelehealthPreview(),
    'queue': const QueuePreview(),
    'create prescription': const CreatePrescriptionPreview(),
  };

  previews.forEach((name, screen) {
    for (final locale in const [Locale('en'), Locale('sw')]) {
      testWidgets('$name (${locale.languageCode}) is marked "not available", inert and makes no request', (tester) async {
        final backend = FakeBackend();
        await pumpScreen(tester, screen, backend, locale: locale);
        expect(find.text(locale.languageCode == 'en' ? 'Not available yet' : 'Bado haipatikani'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Nothing on the body can be pressed, so nothing can be sent.
        expect(find.byType(IgnorePointer), findsWidgets);
        for (final button in tester.widgetList<FilledButton>(find.byType(FilledButton))) {
          expect(button.onPressed, isNull);
        }
        expect(backend.requests, isEmpty);
      });
    }
  });

  testWidgets('the More list separates what works from what is coming and opens previews without any request', (tester) async {
    final backend = FakeBackend();
    await pumpScreen(tester, const MoreScreen(), backend);
    expect(find.text('Available now'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Queue'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Queue'));
    await tester.pumpAndSettle();
    expect(find.text('Not available yet'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });
}
