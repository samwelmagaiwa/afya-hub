import 'package:afya_hub/app/afya_app.dart';
import 'package:afya_hub/app/user_area.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const AfyaApp());
    expect(find.text('Afya Hub'), findsOneWidget);
  });

  group('areaForRoles', () {
    test('verified professional gets the provider area', () {
      expect(areaForRoles(['professional'], professionalVerified: true), UserArea.provider);
    });

    test('unverified professional only sees onboarding', () {
      expect(areaForRoles(['professional'], professionalVerified: false), UserArea.providerOnboarding);
    });

    test('patient and unknown roles get the least-privileged area', () {
      expect(areaForRoles(['patient'], professionalVerified: false), UserArea.patient);
      expect(areaForRoles(['admin', 'something-else'], professionalVerified: true), UserArea.patient);
      expect(areaForRoles(const [], professionalVerified: true), UserArea.patient);
    });
  });
}
