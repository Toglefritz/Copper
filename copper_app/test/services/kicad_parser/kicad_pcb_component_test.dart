import 'package:copper_app/services/kicad_parser/kicad_component_pad.dart';
import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component_position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final KiCadPCBComponentPosition position = KiCadPCBComponentPosition(x: 1, y: 2, rotation: 0);

  group('KiCadPCBComponent', () {
    test('constructs with required and optional fields', () {
      final KiCadPCBComponent c = KiCadPCBComponent(name: 'R', position: position, layer: null, pads: const []);
      expect(c.name, 'R');
      expect(c.layer, isNull);
      expect(c.pads, isEmpty);
      expect((c.description, c.reference, c.value), (null, null, null));
    });

    test('fromSExpr parses every field', () {
      final KiCadPCBComponent c = KiCadPCBComponent.fromSExpr(<dynamic>[
        'footprint',
        'R_0603',
        <dynamic>['layer', 'F.Cu'],
        <dynamic>['descr', 'Resistor'],
        <dynamic>['at', '10', '20', '90'],
        <dynamic>['property', 'Reference', 'R1'],
        <dynamic>['property', 'Value', '10k'],
        <dynamic>['pad', '1', 'smd', <dynamic>['net', '1', 'GND']],
        <dynamic>['pad', '2', 'smd'],
      ]);
      expect(c.name, 'R_0603');
      expect(c.layer, KiCadLayer.fCu);
      expect(c.description, 'Resistor');
      expect(c.reference, 'R1');
      expect(c.value, '10k');
      expect((c.position.x, c.position.y, c.position.rotation), (10.0, 20.0, 90.0));
      expect(c.pads.length, 2);
      expect(c.pads.first.net?.name, 'GND');
    });

    test('fromSExpr tolerates incomplete optional elements', () {
      final KiCadPCBComponent c = KiCadPCBComponent.fromSExpr(<dynamic>[
        'footprint',
        'X',
        <dynamic>['layer'],
        <dynamic>['descr'],
        <dynamic>['at', '1', '2'],
        <dynamic>['property', 'Reference'],
        <dynamic>['property', 'Value', <dynamic>['nested']],
      ]);
      expect(c.layer, isNull);
      expect(c.description, isNull);
      expect(c.reference, isNull);
      expect(c.value, isNull);
      expect(c.pads, isEmpty);
    });

    test('fromSExpr without layer element gives null layer', () {
      final KiCadPCBComponent c = KiCadPCBComponent.fromSExpr(<dynamic>[
        'footprint',
        'X',
        <dynamic>['at', '1', '2'],
      ]);
      expect(c.layer, isNull);
    });

    test('fromSExpr throws when the position is missing', () {
      expect(() => KiCadPCBComponent.fromSExpr(<dynamic>['footprint', 'X']), throwsRangeError);
    });

    test('toJson writes nested values', () {
      final KiCadPCBComponent c = KiCadPCBComponent(
        name: 'R',
        position: position,
        layer: KiCadLayer.fCu,
        description: 'd',
        reference: 'R1',
        value: '1k',
        pads: <KiCadComponentPad>[KiCadComponentPad(code: 1, type: 'smd', net: null)],
      );
      final Map<String, dynamic> json = c.toJson();
      expect(json['name'], 'R');
      expect(json['layer'], 'F.Cu');
      expect(KiCadPCBComponent.fromJson(json).layer, KiCadLayer.fCu);
      expect(json['position'], <String, dynamic>{'x': 1.0, 'y': 2.0, 'rotation': 0.0});
      expect(json['pads'], hasLength(1));
      expect((json['pads'] as List<dynamic>).first, containsPair('type', 'smd'));
    });

    test('fromJson parses fields, layer by id, and pads', () {
      final KiCadPCBComponent c = KiCadPCBComponent.fromJson(<String, dynamic>{
        'name': 'R',
        'layer': 'B.Cu',
        'position': <String, dynamic>{'x': 1.0, 'y': 2.0, 'rotation': 3.0},
        'description': 'd',
        'reference': 'R1',
        'value': '1k',
        'pads': <dynamic>[
          <String, dynamic>{'code': 1, 'type': 'smd', 'net': null},
        ],
      });
      expect(c.layer, KiCadLayer.bcu);
      expect((c.description, c.reference, c.value), ('d', 'R1', '1k'));
      expect(c.pads.single.code, 1);
    });

    test('fromJson accepts the legacy enum name for the layer', () {
      final KiCadPCBComponent c = KiCadPCBComponent.fromJson(<String, dynamic>{
        'name': 'R',
        'layer': 'bcu',
        'position': <String, dynamic>{'x': 1.0, 'y': 2.0, 'rotation': 3.0},
        'pads': <dynamic>[],
      });
      expect(c.layer, KiCadLayer.bcu);
    });

    test('fromJson accepts a null layer', () {
      final KiCadPCBComponent c = KiCadPCBComponent.fromJson(<String, dynamic>{
        'name': 'R',
        'layer': null,
        'position': <String, dynamic>{'x': 1.0, 'y': 2.0, 'rotation': 3.0},
        'pads': <dynamic>[],
      });
      expect(c.layer, isNull);
    });

    test('fromJson throws FormatException on malformed input', () {
      expect(() => KiCadPCBComponent.fromJson(<String, dynamic>{'name': 1}), throwsFormatException);
    });
  });
}
