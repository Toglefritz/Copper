import 'dart:convert';

import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component_position.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../helpers/http_harness.dart';
import '../../helpers/token_factory.dart';

KiCadPCBDesign buildDesign() {
  return KiCadPCBDesign(
    fileName: 'board.kicad_pcb',
    version: '1',
    generator: 'pcbnew',
    generatorVersion: '9.0',
    layers: <KiCadPCBLayer>[KiCadPCBLayer(index: 0, type: KiCadLayer.fCu, purpose: 'signal')],
    components: <KiCadPCBComponent>[
      KiCadPCBComponent(
        name: 'R',
        position: KiCadPCBComponentPosition(x: 1, y: 2, rotation: 0),
        layer: null,
        pads: const [],
      ),
    ],
    nets: <KiCadPCBNet>[KiCadPCBNet(code: 1, name: 'GND')],
  );
}

void main() {
  tearDown(() {
    AuthenticationService.cachedToken = null;
  });

  group('KiCadPCBDesign.fromKiCadSExpr', () {
    test('parses a full structure', () {
      final KiCadPCBDesign d = KiCadPCBDesign.fromKiCadSExpr(
        fileName: 'a.kicad_pcb',
        data: <String, dynamic>{
          'kicad_pcb': <dynamic>[
            <dynamic>['version', '20241229'],
            <dynamic>['generator', 'pcbnew'],
            <dynamic>['generator_version', '9.0'],
            <dynamic>[
              'layers',
              <dynamic>['0', 'F.Cu', 'signal'],
              <dynamic>['31', 'B.Cu', 'signal'],
            ],
            <dynamic>['net', '0', ''],
            <dynamic>['net', '1', 'GND'],
            <dynamic>[
              'footprint',
              'R',
              <dynamic>['at', '1', '2'],
            ],
          ],
        },
      );
      expect(d.fileName, 'a.kicad_pcb');
      expect(d.id, isNull);
      expect(d.description, isNull);
      expect((d.version, d.generator, d.generatorVersion), ('20241229', 'pcbnew', '9.0'));
      expect(d.layers.map((KiCadPCBLayer l) => l.index), <int>[0, 31]);
      expect(d.nets.map((KiCadPCBNet n) => n.name), <String?>['', 'GND']);
      expect(d.components.single.name, 'R');
    });

    test('defaults to empty collections and null metadata', () {
      final KiCadPCBDesign d =
          KiCadPCBDesign.fromKiCadSExpr(fileName: 'e', data: <String, dynamic>{'kicad_pcb': <dynamic>[]});
      expect((d.version, d.generator, d.generatorVersion), (null, null, null));
      expect(d.layers, isEmpty);
      expect(d.components, isEmpty);
      expect(d.nets, isEmpty);
    });

    test('throws FormatException when kicad_pcb is missing or not a list', () {
      expect(
        () => KiCadPCBDesign.fromKiCadSExpr(fileName: 'x', data: <String, dynamic>{}),
        throwsFormatException,
      );
      expect(
        () => KiCadPCBDesign.fromKiCadSExpr(fileName: 'x', data: <String, dynamic>{'kicad_pcb': 'str'}),
        throwsFormatException,
      );
    });
  });

  group('KiCadPCBDesign JSON', () {
    test('toJson writes all fields without id and description', () {
      final Map<String, dynamic> json = buildDesign().toJson();
      expect(json['fileName'], 'board.kicad_pcb');
      expect(json['generatorVersion'], '9.0');
      expect(json['layers'], hasLength(1));
      expect(json['components'], hasLength(1));
      expect(json['nets'], <Map<String, dynamic>>[
        <String, dynamic>{'code': 1, 'name': 'GND'},
      ]);
      expect(json.containsKey('id'), isFalse);
    });

    test('fromJson restores a design including id and description', () {
      final Map<String, dynamic> json = buildDesign().toJson()
        ..['id'] = 'doc-1'
        ..['description'] = 'desc';
      final KiCadPCBDesign d = KiCadPCBDesign.fromJson(jsonDecode(jsonEncode(json)) as Map<String, dynamic>);
      expect(d.id, 'doc-1');
      expect(d.description, 'desc');
      expect(d.fileName, 'board.kicad_pcb');
      expect(d.layers.single.purpose, 'signal');
      expect(d.layers.single.type, KiCadLayer.fCu);
      expect(d.components.single.name, 'R');
      expect(d.nets.single.code, 1);
    });

    test('fromJson rethrows on malformed input', () {
      expect(() => KiCadPCBDesign.fromJson(<String, dynamic>{}), throwsA(isA<TypeError>()));
    });
  });

  group('KiCadPCBDesign.createCloudDocument', () {
    test('stores the returned id on success and sends a bearer token', () async {
      AuthenticationService.cachedToken = buildAuthenticationToken();
      final KiCadPCBDesign d = buildDesign();
      final List<http.Request> requests = <http.Request>[];

      await withMockClient<void>(respondWith('{"id":"new-id"}', 201), d.createCloudDocument, requests: requests);

      expect(d.id, 'new-id');
      expect(requests.single.method, 'POST');
      expect(requests.single.headers['Authorization'], startsWith('Bearer '));
    });

    test('rethrows and leaves id null on a non-201 response', () async {
      AuthenticationService.cachedToken = buildAuthenticationToken();
      final KiCadPCBDesign d = buildDesign();

      await expectLater(
        withMockClient<void>(respondWith('boom', 500), d.createCloudDocument),
        throwsException,
      );
      expect(d.id, isNull);
    });

    test('rethrows when no token is cached', () async {
      final KiCadPCBDesign d = buildDesign();
      await expectLater(
        withMockClient<void>(respondWith('{"id":"x"}', 201), d.createCloudDocument),
        throwsException,
      );
      expect(d.id, isNull);
    });
  });
}
