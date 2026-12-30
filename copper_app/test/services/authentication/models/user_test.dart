import 'package:copper_app/services/authentication/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/token_factory.dart';

void main() {
  group('User', () {
    test('fromToken copies email and name from the id token', () {
      final User user = User.fromToken(
        buildAuthenticationToken(idToken: buildIdTokenJwt(email: 'a@b.com', name: 'A B')),
      );

      expect(user.email, 'a@b.com');
      expect(user.name, 'A B');
    });
  });
}
