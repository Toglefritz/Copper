import 'package:copper_app/services/design_analysis/models/prompt_content.dart';
import 'package:copper_app/services/kicad_parser/kicad_component_pad.dart';
import 'package:copper_app/services/kicad_parser/kicad_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component_position.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_test/flutter_test.dart';

KiCadPCBDesign _design({String? description}) {
  final KiCadPCBNet gnd = KiCadPCBNet(code: 1, name: 'GND');
  return KiCadPCBDesign(
    fileName: 'board.kicad_pcb',
    version: '20241229',
    generator: 'pcbnew',
    generatorVersion: '9.0',
    description: description,
    layers: const [],
    components: <KiCadPCBComponent>[
      KiCadPCBComponent(
        name: 'R_0603',
        layer: KiCadLayer.fCu,
        position: KiCadPCBComponentPosition(x: 10.5, y: 20.25, rotation: 90),
        reference: 'R1',
        pads: <KiCadComponentPad>[KiCadComponentPad(code: 1, type: 'smd', net: gnd)],
      ),
      KiCadPCBComponent(
        name: 'C_0402',
        layer: KiCadLayer.fCu,
        position: KiCadPCBComponentPosition(x: 1, y: 2, rotation: 0),
        reference: 'C1',
        pads: <KiCadComponentPad>[KiCadComponentPad(code: 1, type: 'smd', net: null)],
      ),
    ],
    nets: <KiCadPCBNet>[
      KiCadPCBNet(code: 0, name: null),
      gnd,
    ],
  );
}

void main() {
  group('PromptContent.fromKiCadPCBDesign', () {
    test('builds component, net, and query descriptions', () {
      final PromptContent content = PromptContent.fromKiCadPCBDesign(pcbDesign: _design(), userQuery: 'Is it ok?');

      expect(content.projectDescription, isNull);
      expect(content.componentDescriptions, hasLength(3));
      expect(content.componentDescriptions.first, startsWith('The PCB design contains the following components'));
      expect(content.componentDescriptions[1], contains('A R_0603 at position (10.5, 20.25)'));
      expect(content.componentDescriptions[1], contains('reference identifier R1'));
      // The unnamed net is skipped, leaving the header and the GND net.
      expect(content.netDescriptions, hasLength(2));
      expect(content.netDescriptions[1], 'The GND net connects the following components: R_0603, ');
      expect(content.userQuery, 'The user has provided the following query: Is it ok?');
    });

    test('includes the project description when present', () {
      final PromptContent content =
          PromptContent.fromKiCadPCBDesign(pcbDesign: _design(description: 'A sensor'), userQuery: 'q');

      expect(content.projectDescription, contains('A sensor'));
    });
  });

  group('PromptContent.toString', () {
    test('joins every part on its own line, with the description first', () {
      final PromptContent content =
          PromptContent.fromKiCadPCBDesign(pcbDesign: _design(description: 'A sensor'), userQuery: 'q');

      final List<String> lines = content.toString().trimRight().split('\n');

      expect(lines.first, content.projectDescription);
      expect(lines.last, content.userQuery);
      expect(lines, hasLength(1 + 3 + 2 + 1));
    });

    test('omits the description line when absent', () {
      final PromptContent content = PromptContent.fromKiCadPCBDesign(pcbDesign: _design(), userQuery: 'q');

      expect(content.toString().trimRight().split('\n'), hasLength(3 + 2 + 1));
      expect(content.toString(), isNot(contains('project description')));
    });
  });
}
