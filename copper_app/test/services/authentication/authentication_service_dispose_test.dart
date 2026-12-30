import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:flutter_test/flutter_test.dart';

// This lives in its own file because dispose() permanently closes the static auth state stream. Each test file runs
// in its own isolate, so other test files are unaffected.
void main() {
  test('dispose closes the auth state stream', () async {
    final Future<void> done = AuthenticationService.authStateChanges.drain<void>();

    AuthenticationService.dispose();

    await expectLater(done, completes);
  });
}
