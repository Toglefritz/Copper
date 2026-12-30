import 'package:copper_app/services/kicad_parser/kicad_component_pad.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KiCadComponentPad', () {
    test('constructs with code, type, and net', () {
      final KiCadComponentPad pad =
          KiCadComponentPad(code: 1, type: 'smd', net: KiCadPCBNet(code: 1, name: 'GND'));
      expect(pad.code, 1);
      expect(pad.type, 'smd');
      expect(pad.net?.name, 'GND');
    });

    test('fromSExpr parses numbered pad with net', () {
      final KiCadComponentPad pad = KiCadComponentPad.fromSExpr(<dynamic>[
        'pad',
        '2',
        'thru_hole',
        'circle',
        <dynamic>['net', '5', 'VCC'],
      ]);
      expect(pad.code, 2);
      expect(pad.type, 'thru_hole');
      expect(pad.net?.code, 5);
      expect(pad.net?.name, 'VCC');
    });

    test('fromSExpr handles unnumbered pad without net', () {
      final KiCadComponentPad pad = KiCadComponentPad.fromSExpr(<dynamic>['pad', 'np_thru_hole', 'circle']);
      expect(pad.code, isNull);
      expect(pad.type, 'np_thru_hole');
      expect(pad.net, isNull);
    });

    test('toJson and fromJson round trip with a net', () {
      final KiCadComponentPad pad =
          KiCadComponentPad(code: 3, type: 'smd', net: KiCadPCBNet(code: 1, name: 'GND'));
      expect(pad.toJson(), <String, dynamic>{
        'code': 3,
        'type': 'smd',
        'net': <String, dynamic>{'code': 1, 'name': 'GND'},
      });
      final KiCadComponentPad copy = KiCadComponentPad.fromJson(pad.toJson());
      expect((copy.code, copy.type, copy.net?.code), (3, 'smd', 1));
    });

    test('fromJson and toJson handle null net', () {
      final KiCadComponentPad pad =
          KiCadComponentPad.fromJson(<String, dynamic>{'code': null, 'type': 'smd', 'net': null});
      expect(pad.net, isNull);
      expect(pad.toJson()['net'], isNull);
    });

    test('fromJson throws on malformed input', () {
      expect(() => KiCadComponentPad.fromJson(<String, dynamic>{'code': 'x'}), throwsException);
    });
  });
}
