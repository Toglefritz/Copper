import 'package:copper_app/services/kicad_parser/kicad_component_pad.dart';
import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component_position.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_test/flutter_test.dart' show equals, expect;
import 'package:kiri_check/kiri_check.dart';

const int _iterations = 100;

Arbitrary<String?> _nullableString() => oneOf(<Arbitrary<dynamic>>[
      string(maxLength: 12),
      constantFrom<String?>(<String?>[null]),
    ]).map((dynamic v) => v as String?);

Arbitrary<KiCadPCBNet> _net() => combine2(integer(min: -1000, max: 100000), _nullableString())
    .map(((int, String?) t) => KiCadPCBNet(code: t.$1, name: t.$2));

Arbitrary<KiCadPCBNet?> _nullableNet() => oneOf(<Arbitrary<dynamic>>[
      _net(),
      constantFrom<KiCadPCBNet?>(<KiCadPCBNet?>[null]),
    ]).map((dynamic v) => v as KiCadPCBNet?);

Arbitrary<int?> _nullableInt() => oneOf(<Arbitrary<dynamic>>[
      integer(min: 0, max: 500),
      constantFrom<int?>(<int?>[null]),
    ]).map((dynamic v) => v as int?);

Arbitrary<KiCadComponentPad> _pad() => combine3(_nullableInt(), _nullableString(), _nullableNet())
    .map(((int?, String?, KiCadPCBNet?) t) => KiCadComponentPad(code: t.$1, type: t.$2, net: t.$3));

Arbitrary<KiCadPCBComponentPosition> _position() => combine3(
      float(min: -1000, max: 1000),
      float(min: -1000, max: 1000),
      float(min: -360, max: 360),
    ).map(((double, double, double) t) => KiCadPCBComponentPosition(x: t.$1, y: t.$2, rotation: t.$3));

Arbitrary<KiCadLayer?> _nullableLayer() => oneOf(<Arbitrary<dynamic>>[
      constantFrom<KiCadLayer>(KiCadLayer.values),
      constantFrom<KiCadLayer?>(<KiCadLayer?>[null]),
    ]).map((dynamic v) => v as KiCadLayer?);

/// Components with a nullable layer.
Arbitrary<KiCadPCBComponent> _component() => combine7(
      string(minLength: 1, maxLength: 12),
      _position(),
      list(_pad(), maxLength: 4),
      _nullableString(),
      _nullableString(),
      _nullableString(),
      _nullableLayer(),
    ).map(
      ((String, KiCadPCBComponentPosition, List<KiCadComponentPad>, String?, String?, String?, KiCadLayer?) t) =>
          KiCadPCBComponent(
        name: t.$1,
        position: t.$2,
        pads: t.$3,
        description: t.$4,
        reference: t.$5,
        value: t.$6,
        layer: t.$7,
      ),
    );

/// Layers with a nullable type.
Arbitrary<KiCadPCBLayer> _layer() => combine3(integer(min: 0, max: 60), string(maxLength: 12), _nullableLayer())
    .map(((int, String, KiCadLayer?) t) => KiCadPCBLayer(index: t.$1, type: t.$3, purpose: t.$2));

void main() {
  property(
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (net)',
    () {
      forAll(
        _net(),
        (KiCadPCBNet net) {
          expect(KiCadPCBNet.fromJson(net.toJson()).toJson(), equals(net.toJson()));
        },
        maxExamples: _iterations,
      );
    },
  );

  property(
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (component)',
    () {
      forAll(
        _component(),
        (KiCadPCBComponent component) {
          expect(KiCadPCBComponent.fromJson(component.toJson()).toJson(), equals(component.toJson()));
        },
        maxExamples: _iterations,
      );
    },
  );

  property(
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (layer)',
    () {
      forAll(
        _layer(),
        (KiCadPCBLayer layer) {
          expect(KiCadPCBLayer.fromJson(layer.toJson()).toJson(), equals(layer.toJson()));
        },
        maxExamples: _iterations,
      );
    },
  );

  property(
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (design)',
    () {
      forAll(
        combine7(
          string(minLength: 1, maxLength: 16),
          _nullableString(),
          _nullableString(),
          _nullableString(),
          list(_layer(), maxLength: 4),
          list(_component(), maxLength: 4),
          list(_net(), maxLength: 4),
        ),
        ((String, String?, String?, String?, List<KiCadPCBLayer>, List<KiCadPCBComponent>, List<KiCadPCBNet>) t) {
          final KiCadPCBDesign design = KiCadPCBDesign(
            fileName: t.$1,
            version: t.$2,
            generator: t.$3,
            generatorVersion: t.$4,
            layers: t.$5,
            components: t.$6,
            nets: t.$7,
          );

          expect(KiCadPCBDesign.fromJson(design.toJson()).toJson(), equals(design.toJson()));
        },
        maxExamples: _iterations,
      );
    },
  );

  property(
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (layer type survives)',
    () {
      forAll(
        combine2(constantFrom<KiCadLayer>(KiCadLayer.values), integer(min: 0, max: 60)),
        ((KiCadLayer, int) t) {
          final KiCadPCBLayer layer = KiCadPCBLayer(index: t.$2, type: t.$1, purpose: 'signal');
          final Map<String, dynamic> json = layer.toJson();

          expect(json['type'], equals(t.$1.id));

          final KiCadPCBLayer restored = KiCadPCBLayer.fromJson(json);

          expect(restored.type, equals(t.$1));
          expect(restored.index, equals(layer.index));
          expect(restored.purpose, equals(layer.purpose));
        },
        maxExamples: _iterations,
      );
    },
  );
}
