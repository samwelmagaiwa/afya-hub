import 'package:afya_hub/app/providers.dart';
import 'package:afya_hub/features/patient/consultations/presentation/medical_records_screen.dart';
import 'package:afya_hub/features/patient/diagnostics/presentation/my_imaging_screen.dart';
import 'package:afya_hub/features/patient/diagnostics/presentation/my_lab_screen.dart';
import 'package:afya_hub/features/patient/home/presentation/home_screen.dart';
import 'package:afya_hub/features/patient/more/presentation/more_screen.dart';
import 'package:afya_hub/features/patient/prescriptions/presentation/prescriptions_screen.dart';
import 'package:afya_hub/shared/models/account_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backend.dart';

/// A tile for a feature that exists opens that feature, never a "coming soon" layout: a patient who meets the layout
/// would think there are no results.
void main() {
  Future<void> open(WidgetTester tester, Widget screen) async {
    await pumpScreen(tester, screen, FakeBackend());
    await tester.pumpAndSettle();
  }

  Future<void> tapAndExpect(WidgetTester tester, String label, Type screen) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(find.byType(screen), findsOneWidget, reason: label);
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('the home screen opens the lab results', (tester) async {
    await open(
      tester,
      HomeScreen(
        account: const AccountContext(account: UserAccount(id: 'u1', active: true, roles: [])),
        onGoTo: (_) {},
      ),
    );
    await tapAndExpect(tester, 'Lab results', MyLabScreen);
  });

  testWidgets('medical records open the lab results, imaging and prescriptions', (tester) async {
    await open(tester, const MedicalRecordsScreen());
    expect(find.textContaining('Soon'), findsNothing);
    await tapAndExpect(tester, 'Lab results', MyLabScreen);
    await tapAndExpect(tester, 'Radiology', MyImagingScreen);
    await tapAndExpect(tester, 'Prescriptions', PrescriptionsScreen);
  });

  testWidgets('More lists lab results and prescriptions once, as working features', (tester) async {
    await open(tester, const MoreScreen());
    // Tall enough for the whole list to be built.
    tester.view.physicalSize = const Size(800, 8000);
    await tester.pumpAndSettle();
    expect(find.text('Lab results'), findsNothing);
    await tapAndExpect(tester, 'Lab tests', MyLabScreen);
    await tapAndExpect(tester, 'Prescriptions', PrescriptionsScreen);
  });
}
