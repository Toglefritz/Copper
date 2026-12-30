import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KiCadPCBLayer', () {
    test('constructs with index, type, and purpose', () {
      final KiCadPCBLayer layer = KiCadPCBLayer(index: 0, type: KiCadLayer.fCu, purpose: 'signal');
      expect(layer.index, 0);
      expect(layer.type, KiCadLayer.fCu);
      expect(layer.purpose, 'signal');
    });

    test('fromSExpr parses all three fields', () {
      final KiCadPCBLayer layer = KiCadPCBLayer.fromSExpr(<dynamic>['31', 'B.Cu', 'signal']);
      expect(layer.index, 31);
      expect(layer.type, KiCadLayer.bcu);
      expect(layer.purpose, 'signal');
    });

    test('fromSExpr defaults type and purpose when absent', () {
      final KiCadPCBLayer layer = KiCadPCBLayer.fromSExpr(<dynamic>['5']);
      expect(layer.index, 5);
      expect(layer.type, isNull);
      expect(layer.purpose, 'unknown');
    });

    test('fromSExpr yields a null type for unknown layer names', () {
      expect(KiCadPCBLayer.fromSExpr(<dynamic>['9', 'Weird.Layer', 'user']).type, isNull);
    });

    test('fromSExpr throws for a non-numeric index', () {
      expect(() => KiCadPCBLayer.fromSExpr(<dynamic>['x']), throwsFormatException);
    });

    test('toJson writes the layer id for the type', () {
      final KiCadPCBLayer layer = KiCadPCBLayer(index: 1, type: KiCadLayer.bcu, purpose: 'signal');
      expect(layer.toJson(), <String, dynamic>{'index': 1, 'type': 'B.Cu', 'purpose': 'signal'});
      expect(KiCadPCBLayer.fromJson(layer.toJson()).type, KiCadLayer.bcu);
      expect(KiCadPCBLayer(index: 2, type: null, purpose: 'user').toJson()['type'], isNull);
    });

    test('fromJson parses type by layer id and accepts null', () {
      final KiCadPCBLayer layer =
          KiCadPCBLayer.fromJson(<String, dynamic>{'index': 1, 'type': 'F.Cu', 'purpose': 'signal'});
      expect(layer.type, KiCadLayer.fCu);
      expect(KiCadPCBLayer.fromJson(<String, dynamic>{'index': 1, 'type': null, 'purpose': 'x'}).type, isNull);
    });

    test('fromJson accepts the legacy enum name for the type', () {
      final KiCadPCBLayer layer =
          KiCadPCBLayer.fromJson(<String, dynamic>{'index': 1, 'type': 'fCu', 'purpose': 'signal'});
      expect(layer.type, KiCadLayer.fCu);
    });

    test('fromJson throws FormatException on malformed input', () {
      expect(() => KiCadPCBLayer.fromJson(<String, dynamic>{'index': 'a', 'purpose': 'x'}), throwsFormatException);
    });
  });
}
