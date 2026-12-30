import 'dart:typed_data';
import 'dart:ui';

import 'package:copper_app/screens/design_overview/components/schematic/schematic_painter.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:flutter/material.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';

import '../design_overview_test_support.dart';

void main() {
  SchematicPainter painterFor(List<KiCadPCBComponent> components) =>
      SchematicPainter(
        components: components,
        componentColor: Colors.red,
        connectionColor: Colors.green,
        textColor: Colors.blue,
      );

  Future<Image> render(SchematicPainter painter) async {
    final PictureRecorder recorder = PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    painter.paint(canvas, const Size(900, 400));
    return recorder.endRecording().toImage(900, 400);
  }

  Future<bool> hasColor(Image image, Color color) async {
    final ByteData data = (await image.toByteData())!;
    for (int i = 0; i < data.lengthInBytes; i += 4) {
      if (data.getUint8(i) == (color.r * 255).round() &&
          data.getUint8(i + 1) == (color.g * 255).round() &&
          data.getUint8(i + 2) == (color.b * 255).round() &&
          data.getUint8(i + 3) > 0) {
        return true;
      }
    }
    return false;
  }

  testWidgets('paints nothing for an empty list', (tester) async {
    await tester.runAsync(() async {
      final Image image = await render(painterFor([]));
      expect(await hasColor(image, Colors.red), isFalse);
    });
  });

  testWidgets('draws components, shared-net connections, and labels',
      (tester) async {
    await tester.runAsync(() async {
      // Six components so the grid wraps to a second row; pads share net "GND", one pad has no net,
      // and one has an unnamed net with a code.
      final painter = painterFor([
        component('A', [pad(1, 'GND'), pad(2, null)]),
        component('B', [pad(1, 'GND')]),
        component('C', [padWithUnnamedNet(3)]),
        component('D', [padWithUnnamedNet(3)]),
        component('E', [pad(1, 'X')]),
        component('F', [pad(1, 'X')]),
      ]);
      final Image image = await render(painter);
      expect(await hasColor(image, Colors.red), isTrue);
      expect(await hasColor(image, Colors.green), isTrue);
      expect(await hasColor(image, Colors.blue), isTrue);
    });
  });

  test('always repaints', () {
    final SchematicPainter p = painterFor([]);
    expect(p.shouldRepaint(painterFor([])), isTrue);
  });
}
