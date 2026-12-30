import 'package:copper_app/services/kicad_parser/kicad_pcb_component_position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KiCadPCBComponentPosition', () {
    test('constructs with x, y, and rotation', () {
      final KiCadPCBComponentPosition p = KiCadPCBComponentPosition(x: 1, y: 2, rotation: 3);
      expect((p.x, p.y, p.rotation), (1.0, 2.0, 3.0));
    });

    test('fromSExpr parses x, y, and rotation', () {
      final KiCadPCBComponentPosition p = KiCadPCBComponentPosition.fromSExpr(<dynamic>['at', '10.5', '-20.25', '90']);
      expect((p.x, p.y, p.rotation), (10.5, -20.25, 90.0));
    });

    test('fromSExpr defaults rotation to zero', () {
      expect(KiCadPCBComponentPosition.fromSExpr(<dynamic>['at', '1', '2']).rotation, 0.0);
    });

    test('fromSExpr throws on missing or non-numeric coordinates', () {
      expect(() => KiCadPCBComponentPosition.fromSExpr(<dynamic>[]), throwsRangeError);
      expect(() => KiCadPCBComponentPosition.fromSExpr(<dynamic>['at', 'a', '2']), throwsFormatException);
    });

    test('toJson and fromJson round trip', () {
      final KiCadPCBComponentPosition p = KiCadPCBComponentPosition(x: 1.5, y: 2.5, rotation: 45);
      expect(p.toJson(), <String, dynamic>{'x': 1.5, 'y': 2.5, 'rotation': 45.0});
      final KiCadPCBComponentPosition copy = KiCadPCBComponentPosition.fromJson(p.toJson());
      expect((copy.x, copy.y, copy.rotation), (1.5, 2.5, 45.0));
    });

    test('fromJson throws FormatException on malformed input', () {
      expect(
        () => KiCadPCBComponentPosition.fromJson(<String, dynamic>{'x': 'a', 'y': 1.0, 'rotation': 0.0}),
        throwsFormatException,
      );
      expect(() => KiCadPCBComponentPosition.fromJson(<String, dynamic>{}), throwsFormatException);
    });
  });
}
