import 'package:copper_app/services/kicad_parser/kicad_component_pad.dart';
import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component_position.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_test/flutter_test.dart' show equals, expect, isNull;
import 'package:kiri_check/kiri_check.dart';

// KNOWN DEFECT (documented, production code intentionally unchanged):
// `KiCadPCBLayer.toJson` and `KiCadPCBComponent.toJson` serialize a layer using the enum `name` (e.g. 'fCu'), but
// the `fromJson` constructors resolve it with `KiCadLayer.fromName`, which matches on the layer `id` (e.g. 'F.Cu').
// A non-null layer type therefore deserializes to null. The round-trip property is asserted for every model with
// layer types left null, and the lossy behavior for non-null layer types is asserted separately below.

const int _iterations = 100;

Arbitrary<String?> _nullableString() =>
    oneOf(<Arbitrary<dynamic>>[string(maxLength: 12), constantFrom<String?>(<String?>[null])])
        .map((dynamic v) => v as String?);

Arbitrary<KiCadPCBNet> _net() => combine2(integer(min: -1000, max: 100000), _nullableString())
    .map(((int, String?) t) => KiCadPCBNet(code: t.$1, name: t.$2));

Arbitrary<KiCadPCBNet?> _nullableNet() =>
    oneOf(<Arbitrary<dynamic>>[_net(), constantFrom<KiCadPCBNet?>(<KiCadPCBNet?>[null])])
        .map((dynamic v) => v as KiCadPCBNet?);

Arbitrary<int?> _nullableInt() => oneOf(<Arbitrary<dynamic>>[integer(min: 0, max: 500), constantFrom<int?>(<int?>[null])])
    .map((dynamic v) => v as int?);

Arbitrary<KiCadComponentPad> _pad() => combine3(_nullableInt(), _nullableString(), _nullableNet())
    .map(((int?, String?, KiCadPCBNet?) t) => KiCadComponentPad(code: t.$1, type: t.$2, net: t.$3));

Arbitrary<KiCadPCBComponentPosition> _position() => combine3(
      float(min: -1000, max: 1000),
      float(min: -1000, max: 1000),
      float(min: -360, max: 360),
    ).map(((double, double, double) t) => KiCadPCBComponentPosition(x: t.$1, y: t.$2, rotation: t.$3));

/// Components with a null layer (see the known defect note at the top of this file).
Arbitrary<KiCadPCBComponent> _component() => combine7(
      string(minLength: 1, maxLength: 12),
      _position(),
      list(_pad(), maxLength: 4),
      _nullableString(),
      _nullableString(),
      _nullableString(),
      constantFrom<KiCadLayer?>(<KiCadLayer?>[null]),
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

/// Layers with a null type (see the known defect note at the top of this file).
Arbitrary<KiCadPCBLayer> _layerWithoutType() => combine2(integer(min: 0, max: 60), string(maxLength: 12))
    .map(((int, String) t) => KiCadPCBLayer(index: t.$1, type: null, purpose: t.$2));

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
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (layer without type)',
    () {
      forAll(
        _layerWithoutType(),
        (KiCadPCBLayer layer) {
          expect(KiCadPCBLayer.fromJson(layer.toJson()).toJson(), equals(layer.toJson()));
        },
        maxExamples: _iterations,
      );
    },
  );

  property(
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (design, no layer types)',
    () {
      forAll(
        combine7(
          string(minLength: 1, maxLength: 16),
          _nullableString(),
          _nullableString(),
          _nullableString(),
          list(_layerWithoutType(), maxLength: 4),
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

  // Documents the observed behavior of the known defect: the layer type does not survive a JSON round trip.
  property(
    'Feature: copper_app_tests, Property 2: KiCad model JSON round trip (layer type is lost, known defect)',
    () {
      forAll(
        combine2(constantFrom<KiCadLayer>(KiCadLayer.values), integer(min: 0, max: 60)),
        ((KiCadLayer, int) t) {
          final KiCadPCBLayer layer = KiCadPCBLayer(index: t.$2, type: t.$1, purpose: 'signal');
          final Map<String, dynamic> json = layer.toJson();

          // toJson writes the enum name, not the KiCad id.
          expect(json['type'], equals(t.$1.name));

          final KiCadPCBLayer restored = KiCadPCBLayer.fromJson(json);

          // fromJson looks the name up by id, so the type is lost. Index and purpose do round trip.
          expect(restored.type, isNull);
          expect(restored.index, equals(layer.index));
          expect(restored.purpose, equals(layer.purpose));
        },
        maxExamples: _iterations,
      );
    },
  );
}
