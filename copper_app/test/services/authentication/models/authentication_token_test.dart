import 'package:copper_app/services/authentication/models/authentication_token.dart';
import 'package:copper_app/services/authentication/models/id_token.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/token_factory.dart';

void main() {
  group('AuthenticationToken', () {
    test('fromJson parses a valid response with a JWT id_token', () {
      final DateTime before = DateTime.now();
      final String jwt = buildIdTokenJwt();
      final AuthenticationToken token = AuthenticationToken.fromJson(buildTokenResponseJson(idToken: jwt));

      expect(token.token, 'access-token');
      expect(token.tokenType, 'Bearer');
      expect(token.expiresIn, 3600);
      expect(token.scopes, 'openid profile');
      expect(token.refreshToken, 'refresh-token');
      expect(token.rawIdToken, jwt);
      expect(token.idToken.email, 'jane@example.com');
      expect(token.expiresAt.isAfter(before.add(const Duration(seconds: 3599))), isTrue);
    });

    test('fromJson treats a missing expires_in as already expired', () {
      final AuthenticationToken token = AuthenticationToken.fromJson(buildTokenResponseJson(expiresIn: null));

      expect(token.expiresIn, isNull);
      expect(token.expiresAt.difference(DateTime.now()).inSeconds.abs(), lessThanOrEqualTo(2));
    });

    test('fromJson with id_token as a map parses the claims and leaves rawIdToken empty', () {
      final Map<String, dynamic> json = buildTokenResponseJson();
      json['id_token'] = IdToken.fromJwt(buildIdTokenJwt()).toJson();

      final AuthenticationToken token = AuthenticationToken.fromJson(json);
      expect(token.idToken.email, 'jane@example.com');
      expect(token.rawIdToken, '');
    });

    test('fromJson throws when id_token is neither a String nor a map', () {
      final Map<String, dynamic> json = buildTokenResponseJson()..['id_token'] = 42;

      expect(() => AuthenticationToken.fromJson(json), throwsException);
    });

    test('fromJson throws when a required field is missing', () {
      final Map<String, dynamic> json = buildTokenResponseJson()..remove('access_token');

      expect(() => AuthenticationToken.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('fromJson throws on a malformed JWT id_token', () {
      expect(() => AuthenticationToken.fromJson(buildTokenResponseJson(idToken: 'garbage')), throwsException);
    });

    group('toJson', () {
      test('includes expires_in and expires_at, and writes the raw id token string', () {
        final AuthenticationToken token = buildAuthenticationToken();
        final Map<String, dynamic> json = token.toJson();

        expect(json['expires_in'], 3600);
        expect(json['expires_at'], token.expiresAt.toIso8601String());
        expect(json['access_token'], 'access-token');
        expect(json['token_type'], 'Bearer');
        expect(json['scope'], 'openid profile');
        expect(json['refresh_token'], 'refresh-token');
        expect(json['id_token'], token.rawIdToken);
      });

      test('omits expires_in when unknown', () {
        final AuthenticationToken token = buildAuthenticationToken(expiresIn: null);

        expect(token.toJson().containsKey('expires_in'), isFalse);
      });

      test('round trips: fromJson(toJson()) restores the token, including expiry', () {
        final AuthenticationToken token = buildAuthenticationToken();
        final AuthenticationToken restored = AuthenticationToken.fromJson(token.toJson());

        expect(restored.token, token.token);
        expect(restored.tokenType, token.tokenType);
        expect(restored.scopes, token.scopes);
        expect(restored.refreshToken, token.refreshToken);
        expect(restored.rawIdToken, token.rawIdToken);
        expect(restored.idToken.email, token.idToken.email);
        expect(restored.expiresIn, token.expiresIn);
        expect(restored.expiresAt, token.expiresAt);
      });
    });

    test('toString returns the toJson map as a string', () {
      final AuthenticationToken token = buildAuthenticationToken();

      expect(token.toString(), token.toJson().toString());
    });
  });
}
