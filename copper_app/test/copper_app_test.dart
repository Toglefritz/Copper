import 'dart:async';

import 'package:copper_app/components/loaders/pulsing_grid_loader.dart';
import 'package:copper_app/copper_app.dart';
import 'package:copper_app/screens/onboarding/onboarding_route.dart';
import 'package:copper_app/screens/setup/setup_route.dart';
import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/theme/copper_app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/http_harness.dart';
import 'helpers/token_factory.dart';

void main() {
  tearDown(() async {
    // Never call AuthenticationService.dispose(): the broadcast controller is static and shared across tests.
    AuthenticationService.cachedToken = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('shows OnboardingRoute and configures MaterialApp when signed out', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(const CopperApp());
    await tester.pump();
    await tester.pump();

    expect(find.byType(OnboardingRoute), findsOneWidget);
    expect(find.byType(SetupRoute), findsNothing);
    expect(find.byType(PulsingGridLoader), findsNothing);

    final MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'Copper');
    expect(app.debugShowCheckedModeBanner, isFalse);
    expect(app.localizationsDelegates, AppLocalizations.localizationsDelegates);
    expect(app.supportedLocales, AppLocalizations.supportedLocales);
    expect(app.theme?.brightness, Brightness.light);
    expect(app.darkTheme?.brightness, Brightness.dark);
    expect(app.theme?.colorScheme.primary, CopperAppTheme.lightTheme.colorScheme.primary);
    expect(app.darkTheme?.colorScheme.primary, CopperAppTheme.darkTheme.colorScheme.primary);
  });

  testWidgets('shows loading indicator while initialization is pending, then SetupRoute when signed in',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'refresh_token': 'stored-refresh-token'});

    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final Completer<void> release = Completer<void>();
    final List<http.Request> requests = <http.Request>[];

    await withMockClient(
      (http.Request request) async {
        if (request.url.path.endsWith('/oauth2/v2.0/token')) {
          await release.future;
          return http.Response(
            buildTokenResponseBody(refreshToken: 'new-refresh-token'),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response('[]', 200, headers: <String, String>{'content-type': 'application/json'});
      },
      () async {
        await tester.pumpWidget(const CopperApp());
        await tester.pump();
        await tester.pump();

        expect(find.byType(PulsingGridLoader), findsOneWidget);
        expect(find.byType(OnboardingRoute), findsNothing);
        expect(find.byType(SetupRoute), findsNothing);

        release.complete();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
        await tester.pump();

        expect(find.byType(SetupRoute), findsOneWidget);
        expect(AuthenticationService.cachedToken, isNotNull);
        expect(AuthenticationService.cachedToken!.refreshToken, 'new-refresh-token');

        // Let any pending work in the setup screen finish.
        await tester.pump();
      },
      requests: requests,
    );

    expect(requests.first.url.path, endsWith('/oauth2/v2.0/token'));
    expect(requests.first.bodyFields['refresh_token'], 'stored-refresh-token');
  });

  testWidgets('shows OnboardingRoute after a failed token refresh', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'refresh_token': 'bad-token'});

    await withMockClient(respondWith('{"error":"invalid_grant"}', 400), () async {
      await tester.pumpWidget(const CopperApp());
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      await tester.pump();

      expect(find.byType(OnboardingRoute), findsOneWidget);
      expect(AuthenticationService.cachedToken, isNull);
    });
  });
}
