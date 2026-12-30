import 'package:copper_app/services/authentication/models/id_token.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/token_factory.dart';

void main() {
  group('IdToken', () {
    test('fromJwt parses every claim from a valid JWT', () {
      final IdToken token = IdToken.fromJwt(buildIdTokenJwt());

      expect(token.aud, 'test-client-id');
      expect(token.iss, 'https://login.example.com/test-tenant/v2.0');
      // JWT.sign stamps its own iat, so only check that it is a positive timestamp.
      expect(token.iat, greaterThan(1700000000));
      expect(token.nbf, 1700000000);
      expect(token.exp, 1900000000);
      expect(token.email, 'jane@example.com');
      expect(token.name, 'Jane Tester');
      expect(token.sub, 'subject-123');
    });

    test('fromJwt throws on a malformed JWT', () {
      expect(() => IdToken.fromJwt('not-a-jwt'), throwsException);
    });

    test('fromJson throws when a required field is missing', () {
      final Map<String, dynamic> json = IdToken.fromJwt(buildIdTokenJwt()).toJson()..remove('email');

      expect(() => IdToken.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('toJson and fromJson round trip', () {
      final IdToken original = IdToken.fromJwt(buildIdTokenJwt());
      final IdToken copy = IdToken.fromJson(original.toJson());

      expect(copy.toJson(), original.toJson());
      expect(original.toJson().keys, containsAll(<String>['aud', 'iss', 'iat', 'nbf', 'exp', 'email', 'name', 'sub']));
    });
  });
}
