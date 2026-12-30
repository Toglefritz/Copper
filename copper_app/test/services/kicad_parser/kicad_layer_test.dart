import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KiCadLayer', () {
    test('fromName finds every layer by its id', () {
      for (final KiCadLayer layer in KiCadLayer.values) {
        expect(KiCadLayer.fromName(layer.id), layer);
      }
    });

    test('fromName returns null for unknown names', () {
      expect(KiCadLayer.fromName('Nope.Cu'), isNull);
      expect(KiCadLayer.fromName(''), isNull);
    });

    test('fromJsonValue accepts both the id and the legacy enum name', () {
      for (final KiCadLayer layer in KiCadLayer.values) {
        expect(KiCadLayer.fromJsonValue(layer.id), layer);
        expect(KiCadLayer.fromJsonValue(layer.name), layer);
      }
      expect(KiCadLayer.fromJsonValue('Nope'), isNull);
    });

    test('exposes id and description', () {
      expect(KiCadLayer.fCu.id, 'F.Cu');
      expect(KiCadLayer.fCu.description, 'Front copper layer');
      expect(KiCadLayer.edgeCuts.description, 'Board outline layer');
    });

    test('ids are unique', () {
      final Set<String> ids = KiCadLayer.values.map((KiCadLayer l) => l.id).toSet();
      expect(ids.length, KiCadLayer.values.length);
    });
  });
}
