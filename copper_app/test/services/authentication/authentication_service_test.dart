import 'dart:async';

import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/authentication/browser/browser_seam.dart';
import 'package:copper_app/services/authentication/models/user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_browser_seam.dart';
import '../../helpers/http_harness.dart';
import '../../helpers/token_factory.dart';

void main() {
  late FakeBrowserSeam seam;
  late BrowserSeam originalSeam;
  late List<User?> emitted;
  late StreamSubscription<User?> subscription;

  setUp(() {
    originalSeam = AuthenticationService.browserSeam;
    seam = FakeBrowserSeam();
    AuthenticationService.browserSeam = seam;
    AuthenticationService.cachedToken = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    emitted = <User?>[];
    // The state stream is static and broadcast, so subscribe before triggering anything.
    subscription = AuthenticationService.authStateChanges.listen(emitted.add);
  });

  tearDown(() async {
    await subscription.cancel();
    await seam.close();
    AuthenticationService.browserSeam = originalSeam;
    AuthenticationService.cachedToken = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  /// Lets stream events be delivered to [emitted].
  Future<void> pump() => Future<void>.delayed(Duration.zero);

  /// Starts [AuthenticationService.authenticate], delivers [message], and returns the pending future.
  Future<void> signIn(String message) {
    final Future<void> result = AuthenticationService.authenticate();
    seam.emitMessage(message);
    return result;
  }

  group('authenticate', () {
    test('success emits a User, caches the token, and stores the refresh token', () async {
      final List<http.Request> requests = <http.Request>[];

      await withMockClient<void>(
        respondWith(buildTokenResponseBody(refreshToken: 'stored-refresh', idToken: buildIdTokenJwt(email: 'a@b.c'))),
        () => signIn('https://app.example/?code=abc'),
        requests: requests,
      );
      await pump();

      expect(emitted, hasLength(1));
      expect(emitted.single, isNotNull);
      expect(emitted.single!.email, 'a@b.c');
      expect(AuthenticationService.cachedToken, isNotNull);
      expect(AuthenticationService.cachedToken!.refreshToken, 'stored-refresh');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('refresh_token'), 'stored-refresh');

      expect(seam.openedUrls.single, contains('code_challenge_method=S256'));
      expect(seam.openedNames.single, 'SSO Login');
      expect(seam.allPopupsClosed, isTrue);
      expect(requests.single.bodyFields['code'], 'abc');
      expect(requests.single.bodyFields['grant_type'], 'authorization_code');
    });

    test('ignores messages without a code until one arrives', () async {
      await withMockClient<void>(respondWith(buildTokenResponseBody()), () async {
        final Future<void> result = AuthenticationService.authenticate();
        seam.emitMessage('https://app.example/?state=x');
        await pump();
        expect(seam.allPopupsClosed, isFalse);
        seam.emitMessage('https://app.example/?code=abc');
        await result;
      });
      await pump();

      expect(emitted, hasLength(1));
    });

    test('still completes when the popup is blocked (null popup)', () async {
      seam = FakeBrowserSeam(blockPopups: true);
      AuthenticationService.browserSeam = seam;

      await withMockClient<void>(respondWith(buildTokenResponseBody()), () => signIn('x://y?code=abc'));
      await pump();

      expect(seam.popups, isEmpty);
      expect(emitted.single, isNotNull);
    });

    test('non-200 token response throws and emits nothing', () async {
      await expectLater(
        withMockClient<void>(respondWith('{"error":"bad"}', 400), () => signIn('x://y?code=abc')),
        throwsA(isA<Exception>()),
      );
      await pump();

      expect(emitted, isEmpty);
      expect(AuthenticationService.cachedToken, isNull);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('refresh_token'), isNull);
    });

    testWidgets('token request timing out after 30 seconds throws and emits nothing', (WidgetTester tester) async {
      {
        Object? error;
        unawaited(
          withMockClient<void>(
            (http.Request request) => Completer<http.Response>().future,
            () => signIn('x://y?code=abc'),
          ).then<void>((_) {}, onError: (Object e) => error = e),
        );

        await tester.pump();
        await tester.pump(const Duration(seconds: 31));

        expect(error, isA<TimeoutException>());
        expect(emitted, isEmpty);
      }
    });
  });

  group('initialize', () {
    test('with a stored refresh token that refreshes successfully emits a User and caches the token', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{'refresh_token': 'old-refresh'});
      final List<http.Request> requests = <http.Request>[];

      await withMockClient<void>(
        respondWith(buildTokenResponseBody(refreshToken: 'new-refresh')),
        AuthenticationService.initialize,
        requests: requests,
      );
      await pump();

      expect(requests.single.bodyFields['grant_type'], 'refresh_token');
      expect(requests.single.bodyFields['refresh_token'], 'old-refresh');
      expect(emitted.single, isNotNull);
      expect(AuthenticationService.cachedToken!.refreshToken, 'new-refresh');
    });

    test('with a stored refresh token whose refresh fails emits null and leaves the cache empty', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{'refresh_token': 'old-refresh'});

      await withMockClient<void>(respondWith('{"error":"expired"}', 400), AuthenticationService.initialize);
      await pump();

      expect(emitted, <User?>[null]);
      expect(AuthenticationService.cachedToken, isNull);
    });

    test('with no stored refresh token emits null without any HTTP request', () async {
      final List<http.Request> requests = <http.Request>[];

      await withMockClient<void>(respondWith('{}'), AuthenticationService.initialize, requests: requests);
      await pump();

      expect(emitted, <User?>[null]);
      expect(requests, isEmpty);
    });

    testWidgets('refresh timing out after 30 seconds emits null', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{'refresh_token': 'old-refresh'});

      {
        unawaited(
          withMockClient<void>(
            (http.Request request) => Completer<http.Response>().future,
            AuthenticationService.initialize,
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(seconds: 31));

        expect(emitted, <User?>[null]);
      }
    });
  });

  group('logout', () {
    test('clears the cached token, removes the refresh token, and emits null', () async {
      AuthenticationService.cachedToken = buildAuthenticationToken();
      SharedPreferences.setMockInitialValues(<String, Object>{'refresh_token': 'r'});

      await AuthenticationService().logout();
      await pump();

      expect(AuthenticationService.cachedToken, isNull);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('refresh_token'), isFalse);
      expect(emitted, <User?>[null]);
    });
  });
}
