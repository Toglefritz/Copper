import 'dart:convert';

import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/database/database_service.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../helpers/http_harness.dart';
import '../../helpers/token_factory.dart';

KiCadPCBDesign _design() => KiCadPCBDesign(
      fileName: 'board.kicad_pcb',
      version: '20241229',
      generator: 'pcbnew',
      generatorVersion: '9.0',
      layers: <KiCadPCBLayer>[],
      components: <KiCadPCBComponent>[],
      nets: <KiCadPCBNet>[],
    );

void main() {
  late List<http.Request> requests;
  late String rawToken;
  final DatabaseService service = DatabaseService();

  setUp(() {
    requests = <http.Request>[];
    final token = buildAuthenticationToken();
    rawToken = token.rawIdToken;
    AuthenticationService.cachedToken = token;
  });

  tearDown(() {
    AuthenticationService.cachedToken = null;
  });

  void expectAuthHeaders(http.Request request) {
    expect(request.headers['Content-Type'], startsWith('application/json'));
    expect(request.headers['Authorization'], 'Bearer $rawToken');
  }

  group('getDesigns', () {
    test('sends GET to /readUserItems and parses the designs', () async {
      final String body = json.encode(<dynamic>[
        <String, dynamic>{
          ..._design().toJson(),
          'id': 'abc',
          'description': 'desc',
        },
        _design().toJson(),
      ]);
      final List<KiCadPCBDesign> designs = await withMockClient(
          respondWith(body), service.getDesigns,
          requests: requests,);

      expect(requests.single.method, 'GET');
      expect(requests.single.url.toString(),
          'https://copperapp.azurewebsites.net/readUserItems',);
      expectAuthHeaders(requests.single);
      expect(designs, hasLength(2));
      expect(designs.first.id, 'abc');
      expect(designs.first.description, 'desc');
      expect(designs.last.id, isNull);
    });

    test('returns an empty list for an empty array', () async {
      final List<KiCadPCBDesign> designs =
          await withMockClient(respondWith('[]'), service.getDesigns);
      expect(designs, isEmpty);
    });

    test('throws on a non-200 response', () async {
      await expectLater(
        withMockClient(respondWith('nope', 500), service.getDesigns,
            requests: requests,),
        throwsA(isA<Exception>()
            .having((Exception e) => e.toString(), 'message', contains('500')),),
      );
    });

    test('throws without sending a request when there is no token', () async {
      AuthenticationService.cachedToken = null;
      await expectLater(
        withMockClient(respondWith('[]'), service.getDesigns,
            requests: requests,),
        throwsA(isA<Exception>()),
      );
      expect(requests, isEmpty);
    });
  });

  group('saveDesign', () {
    test('sends POST to /createItem with the design JSON and returns the id',
        () async {
      final KiCadPCBDesign design = _design();
      final String id = await withMockClient(
        respondWith('{"id":"new-id"}', 201),
        () => service.saveDesign(design),
        requests: requests,
      );

      expect(id, 'new-id');
      expect(requests.single.method, 'POST');
      expect(requests.single.url.toString(),
          'https://copperapp.azurewebsites.net/createItem',);
      expectAuthHeaders(requests.single);
      expect(json.decode(requests.single.body), design.toJson());
    });

    test('throws on a non-201 response', () async {
      await expectLater(
        withMockClient(respondWith('{}'), () => service.saveDesign(_design())),
        throwsA(isA<Exception>()
            .having((Exception e) => e.toString(), 'message', contains('200')),),
      );
      await expectLater(
        withMockClient(
            respondWith('', 400), () => service.saveDesign(_design()),),
        throwsA(isA<Exception>()),
      );
    });

    test('throws without sending a request when there is no token', () async {
      AuthenticationService.cachedToken = null;
      await expectLater(
        withMockClient(
            respondWith('{}', 201), () => service.saveDesign(_design()),
            requests: requests,),
        throwsA(isA<Exception>()),
      );
      expect(requests, isEmpty);
    });
  });

  group('updateDescription', () {
    test('sends PUT to /updateitem with id and description', () async {
      await withMockClient(
        respondWith('{}'),
        () => service.updateDescription(id: 'abc', description: 'New text'),
        requests: requests,
      );

      expect(requests.single.method, 'PUT');
      expect(requests.single.url.toString(),
          'https://copperapp.azurewebsites.net/updateitem',);
      expectAuthHeaders(requests.single);
      expect(json.decode(requests.single.body),
          <String, dynamic>{'id': 'abc', 'description': 'New text'},);
    });

    test('throws on a non-200 response', () async {
      await expectLater(
        withMockClient(
          respondWith('', 404),
          () => service.updateDescription(id: 'abc', description: 'x'),
        ),
        throwsA(isA<Exception>()
            .having((Exception e) => e.toString(), 'message', contains('404')),),
      );
    });

    test('throws without sending a request when there is no token', () async {
      AuthenticationService.cachedToken = null;
      await expectLater(
        withMockClient(
          respondWith('{}'),
          () => service.updateDescription(id: 'abc', description: 'x'),
          requests: requests,
        ),
        throwsA(isA<Exception>()),
      );
      expect(requests, isEmpty);
    });
  });

  group('deleteDesign', () {
    test('sends DELETE to /deleteItem with the id as a query parameter',
        () async {
      await withMockClient(
          respondWith('{}'), () => service.deleteDesign(id: 'abc'),
          requests: requests,);

      expect(requests.single.method, 'DELETE');
      expect(requests.single.url.toString(),
          'https://copperapp.azurewebsites.net/deleteItem?id=abc',);
      expectAuthHeaders(requests.single);
    });

    test('throws on a non-200 response and includes the body in the message',
        () async {
      await expectLater(
        withMockClient(respondWith('not found', 404),
            () => service.deleteDesign(id: 'abc'),),
        throwsA(
          isA<Exception>().having(
            (Exception e) => e.toString(),
            'message',
            allOf(contains('404'), contains('not found')),
          ),
        ),
      );
    });

    test('throws without sending a request when there is no token', () async {
      AuthenticationService.cachedToken = null;
      await expectLater(
        withMockClient(respondWith('{}'), () => service.deleteDesign(id: 'abc'),
            requests: requests,),
        throwsA(isA<Exception>()),
      );
      expect(requests, isEmpty);
    });
  });
}
