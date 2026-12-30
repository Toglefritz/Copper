import 'package:copper_app/services/authentication/models/authentication_token.dart';
import 'package:copper_app/services/authentication/models/user.dart';
import 'package:flutter_test/flutter_test.dart' show equals, expect;
import 'package:kiri_check/kiri_check.dart';

import '../helpers/token_factory.dart';

const int _iterations = 100;

/// Generated claims and token response fields.
typedef _TokenCase = (String email, String name, String access, String refresh, String scope);

Arbitrary<_TokenCase> _tokenCase() => combine5(
      string(minLength: 1, maxLength: 24),
      string(minLength: 1, maxLength: 24),
      string(minLength: 1, maxLength: 24),
      string(minLength: 1, maxLength: 24),
      string(minLength: 1, maxLength: 24),
    );

void main() {
  property(
    'Feature: copper_app_tests, Property 3: Auth token parsing preserves claims',
    () {
      forAll(
        _tokenCase(),
        (_TokenCase c) {
          final Map<String, dynamic> json = buildTokenResponseJson(
            idToken: buildIdTokenJwt(email: c.$1, name: c.$2),
            accessToken: c.$3,
            refreshToken: c.$4,
            scope: c.$5,
          );

          final AuthenticationToken token = AuthenticationToken.fromJson(json);
          final User user = User.fromToken(token);

          expect(user.email, equals(c.$1));
          expect(user.name, equals(c.$2));
          expect(token.refreshToken, equals(c.$4));
          expect(token.token, equals(c.$3));
          expect(token.scopes, equals(c.$5));
        },
        maxExamples: _iterations,
      );
    },
  );
}
