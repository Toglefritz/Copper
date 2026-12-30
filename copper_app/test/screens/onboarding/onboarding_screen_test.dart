import 'package:copper_app/components/buttons/primary_cta_button.dart';
import 'package:copper_app/screens/onboarding/onboarding_controller.dart';
import 'package:copper_app/screens/onboarding/onboarding_route.dart';
import 'package:copper_app/screens/onboarding/onboarding_view.dart';
import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/authentication/browser/browser_seam.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_browser_seam.dart';
import '../../helpers/http_harness.dart';
import '../../helpers/token_factory.dart';

void main() {
  late FakeBrowserSeam seam;
  late BrowserSeam originalSeam;

  setUp(() {
    originalSeam = AuthenticationService.browserSeam;
    seam = FakeBrowserSeam();
    AuthenticationService.browserSeam = seam;
    AuthenticationService.cachedToken = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() async {
    await seam.close();
    AuthenticationService.browserSeam = originalSeam;
    AuthenticationService.cachedToken = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('route creates an OnboardingController that builds an OnboardingView', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(const OnboardingRoute()));

    expect(find.byType(OnboardingRoute), findsOneWidget);
    expect(tester.state(find.byType(OnboardingRoute)), isA<OnboardingController>());
    expect(find.byType(OnboardingView), findsOneWidget);
  });

  testWidgets('view renders localized title, subtitle, logo, and button', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(const OnboardingRoute()));
    final AppLocalizations l10n = AppLocalizations.of(tester.element(find.byType(OnboardingView)))!;

    expect(find.text(l10n.onboardingTitle), findsOneWidget);
    expect(find.text(l10n.onboardingSubtitle), findsOneWidget);
    expect(find.text(l10n.onboardingButton), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(PrimaryCtaButton), findsOneWidget);
  });

  testWidgets('tapping the button opens the sign-in popup via AuthenticationService.authenticate',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(const OnboardingRoute()));
    final AppLocalizations l10n = AppLocalizations.of(tester.element(find.byType(OnboardingView)))!;

    await tester.tap(find.text(l10n.onboardingButton));
    await tester.pump();

    expect(seam.openedUrls, hasLength(1));
    expect(seam.openedUrls.single, contains('oauth2/v2.0/authorize'));
    expect(seam.openedNames.single, 'SSO Login');
  });

  testWidgets('controller sign-in completes and caches a token when the code arrives', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(const OnboardingRoute()));
    final OnboardingController controller = tester.state(find.byType(OnboardingRoute));

    await withMockClient<void>(
      respondWith(buildTokenResponseBody()),
      () async {
        final Future<void> result = controller.handleOnboardingComplete();
        seam.emitMessage('https://app.example/?code=abc');
        await result;
      },
    );

    expect(AuthenticationService.cachedToken, isNotNull);
    expect(seam.allPopupsClosed, isTrue);
  });
}
