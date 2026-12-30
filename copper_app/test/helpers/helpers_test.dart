import 'package:copper_app/services/authentication/models/id_token.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'fake_browser_seam.dart';
import 'http_harness.dart';
import 'pcb_fixtures.dart';
import 'token_factory.dart';

void main() {
  test('FakeBrowserSeam records URLs, emits messages, and records close', () async {
    final FakeBrowserSeam seam = FakeBrowserSeam();
    final Future<String> first = seam.messages.first;
    final popup = seam.openPopup('https://x', 'n')!;
    seam.emitMessage('hello');
    popup.close();
    expect(await first, 'hello');
    expect(seam.openedUrls, <String>['https://x']);
    expect(seam.allPopupsClosed, isTrue);
    expect(FakeBrowserSeam(blockPopups: true).openPopup('u', 'n'), isNull);
    await seam.close();
  });

  test('withMockClient swaps the http client and records requests', () async {
    final List<http.Request> requests = <http.Request>[];
    final http.Response response = await withMockClient<http.Response>(
      respondWith('{"a":1}', 201),
      () => http.get(Uri.parse('https://example.com/x')),
      requests: requests,
    );
    expect(response.statusCode, 201);
    expect(requests.single.url.path, '/x');
  });

  test('token factory builds tokens IdToken and User can read', () {
    final IdToken id = IdToken.fromJwt(buildIdTokenJwt(email: 'a@b.c', name: 'A'));
    expect(id.email, 'a@b.c');
    final user = buildUser(email: 'z@z.z', name: 'Zed');
    expect(user.email, 'z@z.z');
    expect(buildAuthenticationToken().refreshToken, 'refresh-token');
  });

  test('pcb fixtures are balanced and the example loads', () {
    for (final String pcb in <String>[minimalPcb, emptyDesignPcb]) {
      expect('('.allMatches(pcb).length, ')'.allMatches(pcb).length);
    }
    final String? example = loadExamplePcb();
    expect(example == null || example.startsWith('(kicad_pcb'), isTrue);
  });
}
