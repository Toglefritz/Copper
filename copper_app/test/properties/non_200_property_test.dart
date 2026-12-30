import 'dart:async';

import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/authentication/browser/browser_seam.dart';
import 'package:copper_app/services/authentication/models/user.dart';
import 'package:copper_app/services/database/database_service.dart';
import 'package:copper_app/services/design_analysis/design_analysis_service.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:flutter_test/flutter_test.dart' show equals, expect, isEmpty, isNull, isTrue;
import 'package:kiri_check/kiri_check.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_browser_seam.dart';
import '../helpers/http_harness.dart';
import '../helpers/token_factory.dart';

const int _iterations = 200;

/// Every status in 100..599 except 200. The `http` MockClient accepts 1xx and 204 (the Response constructor only
/// requires a non-negative status), so no status needs to be excluded.
Arbitrary<int> _non200Status() => integer(min: 100, max: 599).filter((int s) => s != 200);

KiCadPCBDesign _design() => KiCadPCBDesign(
      fileName: 'board.kicad_pcb',
      version: '20241229',
      generator: 'pcbnew',
      generatorVersion: '9.0',
      layers: const [],
      components: const [],
      nets: const [],
    );

/// Runs [body] and returns the error it throws, or `null` if it completes normally.
Future<Object?> _errorOf(Future<void> Function() body) async {
  try {
    await body();
  } catch (e) {
    return e;
  }
  return null;
}

void main() {
  property(
    'Feature: copper_app_tests, Property 4: Non-200 responses always raise an error',
    () {
      forAll(
        _non200Status(),
        (int status) async {
          final BrowserSeam originalSeam = AuthenticationService.browserSeam;
          final FakeBrowserSeam seam = FakeBrowserSeam();
          AuthenticationService.browserSeam = seam;
          AuthenticationService.cachedToken = null;
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final List<User?> emitted = <User?>[];
          final StreamSubscription<User?> subscription = AuthenticationService.authStateChanges.listen(emitted.add);

          try {
            // Sign-in token exchange: throws and emits no User.
            final Object? signInError = await _errorOf(
              () => withMockClient<void>(respondWith('{}', status), () {
                final Future<void> result = AuthenticationService.authenticate();
                seam.emitMessage('x://y?code=abc');
                return result;
              }),
            );
            await Future<void>.delayed(Duration.zero);
            expect(signInError != null, isTrue);
            expect(emitted, isEmpty);
            expect(AuthenticationService.cachedToken, isNull);

            // Authenticated services: a valid token is cached so only the status can cause the failure.
            AuthenticationService.cachedToken = buildAuthenticationToken();

            final Object? analysisError = await _errorOf(
              () => withMockClient<void>(
                respondWith('ok', status),
                () => DesignAnalysisService().analyzePCBDesign(pcbDesign: _design(), userQuery: 'q'),
              ),
            );
            expect(analysisError != null, isTrue);

            final Object? designsError = await _errorOf(
              () => withMockClient<void>(respondWith('[]', status), () => DatabaseService().getDesigns()),
            );
            expect(designsError != null, isTrue);
            expect(emitted, equals(<User?>[]));
          } finally {
            await subscription.cancel();
            await seam.close();
            AuthenticationService.browserSeam = originalSeam;
            AuthenticationService.cachedToken = null;
            SharedPreferences.setMockInitialValues(<String, Object>{});
          }
        },
        maxExamples: _iterations,
      );
    },
  );
}
