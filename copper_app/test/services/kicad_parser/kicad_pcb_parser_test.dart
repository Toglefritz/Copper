import 'dart:async';

import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/http_harness.dart';
import '../../helpers/pcb_fixtures.dart';

/// The outcome of one call to [KiCadPCBParser.parse].
class _Outcome {
  _Outcome(this.design, this.thrown, this.asyncErrors);

  /// The design returned by the parser, or `null` if it threw.
  final KiCadPCBDesign? design;

  /// The error thrown synchronously by the parser, or `null`.
  final Object? thrown;

  /// Uncaught asynchronous errors, such as the unawaited `createCloudDocument` failure.
  final List<Object> asyncErrors;
}

void main() {
  /// Parses [input] in a mocked HTTP zone, capturing sync and unawaited async errors.
  Future<_Outcome> parse(String input, {String fileName = 'test.kicad_pcb'}) {
    return withMockClient<_Outcome>(respondWith('{}', 500), () async {
      KiCadPCBDesign? design;
      Object? thrown;
      final List<Object> asyncErrors = <Object>[];
      runZonedGuarded(
        () {
          try {
            design =
                KiCadPCBParser.parse(sExprString: input, fileName: fileName);
          } catch (e) {
            thrown = e;
          }
        },
        (Object e, StackTrace s) => asyncErrors.add(e),
      );
      // Let the unawaited createCloudDocument future settle.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return _Outcome(design, thrown, asyncErrors);
    });
  }

  Future<KiCadPCBDesign> parseOk(String input,
      {String fileName = 'test.kicad_pcb',}) async {
    final _Outcome outcome = await parse(input, fileName: fileName);
    expect(outcome.thrown, isNull);
    return outcome.design!;
  }

  group('KiCadPCBParser.parse with inline fixture', () {
    test('extracts header, layers, nets, components, positions and pads',
        () async {
      final KiCadPCBDesign design =
          await parseOk(minimalPcb, fileName: 'minimal.kicad_pcb');

      expect(design.fileName, 'minimal.kicad_pcb');
      expect(design.version, '20241229');
      expect(design.generator, 'pcbnew');
      expect(design.generatorVersion, '9.0');

      expect(design.layers, hasLength(1));
      expect(design.layers.single.index, 0);
      expect(design.layers.single.type, KiCadLayer.fromName('F.Cu'));
      expect(design.layers.single.purpose, 'signal');

      expect(design.nets.map((n) => n.code), <int>[0, 1]);
      expect(design.nets.map((n) => n.name), <String?>[
        null,
        'GND',
      ]); // An empty quoted name is dropped by the tokenizer.

      expect(design.components, hasLength(1));
      final component = design.components.single;
      expect(component.name, 'R_0603');
      expect(component.layer, KiCadLayer.fromName('F.Cu'));
      expect(component.description, 'Resistor 0603');
      expect(component.reference, 'R1');
      expect(component.value, '10k');
      expect(component.position.x, 10.5);
      expect(component.position.y, 20.25);
      expect(component.position.rotation, 90);

      expect(component.pads, hasLength(2));
      expect(component.pads[0].code, 1);
      expect(component.pads[0].type, 'smd');
      expect(component.pads[0].net?.code, 1);
      expect(component.pads[0].net?.name, 'GND');
      expect(component.pads[1].code, 2);
      expect(component.pads[1].net?.code, 0);
    });

    test('parses a design with no layers, nets or footprints', () async {
      final KiCadPCBDesign design =
          await parseOk(emptyDesignPcb, fileName: 'empty.kicad_pcb');

      expect(design.version, '20241229');
      expect(design.layers, isEmpty);
      expect(design.nets, isEmpty);
      expect(design.components, isEmpty);
    });
  });

  group('KiCadPCBParser.parse with example file', () {
    test('parses copper_example_pcb.kicad_pcb into a non-empty design',
        () async {
      final String? content = loadExamplePcb();
      expect(content, isNotNull,
          reason: 'pcb_examples/copper_example_pcb.kicad_pcb must exist',);

      final KiCadPCBDesign design =
          await parseOk(content!, fileName: 'copper_example_pcb.kicad_pcb');

      expect(design.layers, isNotEmpty);
      expect(design.nets, isNotEmpty);
      expect(design.components, isNotEmpty);
      expect(design.components.any((c) => c.pads.isNotEmpty), isTrue);
    });
  });

  group('KiCadPCBParser.parse error handling', () {
    test('empty string throws FormatException', () async {
      final _Outcome outcome = await parse('');
      expect(outcome.thrown, isA<FormatException>());
      expect(outcome.design, isNull);
    });

    test('unmatched closing parenthesis throws FormatException', () async {
      final _Outcome outcome = await parse('(kicad_pcb))');
      expect(outcome.thrown, isA<FormatException>());
      expect(outcome.thrown.toString(), contains('Unmatched closing'));
    });

    test('a bare token where a list is expected throws FormatException',
        () async {
      final _Outcome outcome = await parse('(kicad_pcb foo (version 1))');
      expect(outcome.thrown, isA<FormatException>());
      expect(outcome.thrown.toString(), contains('Malformed KiCAD PCB'));
    });

    test(
        'unmatched opening parenthesis is tolerated and returns a design (current behavior)',
        () async {
      final _Outcome outcome = await parse('(kicad_pcb (version 1)');
      expect(outcome.thrown, isNull);
      expect(outcome.design, isNotNull);
      expect(outcome.design!.version, '1');
    });

    test('a lone unmatched opening parenthesis throws FormatException',
        () async {
      final _Outcome outcome = await parse('(');
      expect(outcome.thrown, isA<FormatException>());
    });
  });

  group('KiCadPCBParser.parse cloud save side effect', () {
    test(
        'without a cached token the save failure is handled and the design id stays null',
        () async {
      final _Outcome outcome = await parse(minimalPcb);

      expect(outcome.thrown, isNull);
      expect(outcome.design!.id, isNull);
      expect(outcome.asyncErrors, isEmpty);
    });
  });
}
