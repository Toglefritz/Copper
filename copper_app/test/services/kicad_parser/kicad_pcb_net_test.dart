import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KiCadPCBNet', () {
    test('constructs with code and name', () {
      final KiCadPCBNet net = KiCadPCBNet(code: 3, name: 'VCC');
      expect(net.code, 3);
      expect(net.name, 'VCC');
    });

    test('fromSExpr parses code and name', () {
      final KiCadPCBNet net = KiCadPCBNet.fromSExpr(<dynamic>['net', '1', 'GND']);
      expect(net.code, 1);
      expect(net.name, 'GND');
    });

    test('fromSExpr leaves name null when absent', () {
      final KiCadPCBNet net = KiCadPCBNet.fromSExpr(<dynamic>['net', '2']);
      expect(net.code, 2);
      expect(net.name, isNull);
    });

    test('fromSExpr throws for a non-numeric code', () {
      expect(() => KiCadPCBNet.fromSExpr(<dynamic>['net', 'x']), throwsFormatException);
    });

    test('toJson and fromJson round trip', () {
      final KiCadPCBNet net = KiCadPCBNet(code: 4, name: 'SDA');
      expect(net.toJson(), <String, dynamic>{'code': 4, 'name': 'SDA'});
      final KiCadPCBNet copy = KiCadPCBNet.fromJson(net.toJson());
      expect(copy.code, 4);
      expect(copy.name, 'SDA');
    });

    test('fromJson accepts a null name', () {
      expect(KiCadPCBNet.fromJson(<String, dynamic>{'code': 0, 'name': null}).name, isNull);
    });

    test('fromJson throws on malformed input', () {
      expect(() => KiCadPCBNet.fromJson(<String, dynamic>{'code': 'x'}), throwsException);
      expect(() => KiCadPCBNet.fromJson(<String, dynamic>{}), throwsException);
    });
  });
}
