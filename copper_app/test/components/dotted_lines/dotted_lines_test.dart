import 'dart:ui' as ui;

import 'package:copper_app/components/dotted_lines/dotted_box_border.dart';
import 'package:copper_app/components/dotted_lines/dotted_divider.dart';
import 'package:copper_app/components/dotted_lines/dotted_line_painter.dart';
import 'package:copper_app/components/dotted_lines/dotted_outlined_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

Canvas _newCanvas() => Canvas(ui.PictureRecorder());

void main() {
  group('DottedLinePainter', () {
    test('paints onto a canvas and never repaints', () {
      final DottedLinePainter painter = DottedLinePainter(dotSize: 3, dotGap: 3, color: Colors.red)
        ..paint(_newCanvas(), const Size(30, 4));
      expect(painter.shouldRepaint(painter), isFalse);
    });

    test('paints nothing for zero width', () {
      DottedLinePainter(dotSize: 3, dotGap: 3, color: Colors.red).paint(_newCanvas(), Size.zero);
    });
  });

  group('DottedDivider', () {
    testWidgets('renders a CustomPaint with a DottedLinePainter', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp(const DottedDivider(height: 2, color: Colors.blue)));

      final Finder finder = find.descendant(of: find.byType(DottedDivider), matching: find.byType(CustomPaint));
      final CustomPaint paint = tester.widget<CustomPaint>(finder);
      expect(paint.painter, isA<DottedLinePainter>());
      expect((paint.painter! as DottedLinePainter).color, Colors.blue);
      expect(paint.size.height, 2);
    });
  });

  group('DottedBoxBorder', () {
    const DottedBoxBorder border = DottedBoxBorder(dotSize: 2, dotGap: 4);

    test('paints with default and explicit radius', () {
      const Rect rect = Rect.fromLTWH(0, 0, 50, 30);
      border
        ..paint(_newCanvas(), rect)
        ..paint(_newCanvas(), rect, borderRadius: BorderRadius.circular(4));
    });

    test('scale multiplies dimensions', () {
      final DottedBoxBorder scaled = border.scale(2) as DottedBoxBorder;
      expect(scaled.dotSize, 4);
      expect(scaled.dotGap, 8);
      expect(scaled.borderRadius, border.borderRadius * 2);
    });

    test('exposes dimensions and sides', () {
      expect(border.dimensions, const EdgeInsets.all(2));
      expect(border.isUniform, isTrue);
      expect(border.top.width, 2);
      expect(border.bottom.width, 2);
      expect(border.top.color, Colors.black);
    });

    test('add throws UnimplementedError', () {
      expect(() => border.add(const DottedBoxBorder()), throwsUnimplementedError);
    });

    test('lerpFrom and lerpTo delegate to the base class', () {
      expect(border.lerpFrom(null, 0.5), isNotNull);
      expect(border.lerpTo(null, 0.5), isNotNull);
    });

    testWidgets('works as a DecoratedBox border', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          const DecoratedBox(
            decoration: BoxDecoration(border: DottedBoxBorder()),
            child: SizedBox(width: 40, height: 40),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('DottedOutlinedBorder', () {
    const DottedOutlinedBorder border = DottedOutlinedBorder(dotSize: 2, dotGap: 4);
    const Rect rect = Rect.fromLTWH(0, 0, 50, 30);

    test('paints onto a canvas', () {
      border.paint(_newCanvas(), rect);
    });

    test('copyWith uses side color or keeps own', () {
      expect((border.copyWith(side: const BorderSide(color: Colors.red)) as DottedOutlinedBorder).color, Colors.red);
      expect((border.copyWith() as DottedOutlinedBorder).color, Colors.black);
    });

    test('scale multiplies dimensions', () {
      final DottedOutlinedBorder scaled = border.scale(3) as DottedOutlinedBorder;
      expect(scaled.dotSize, 6);
      expect(scaled.dotGap, 12);
    });

    test('paths are rounded rect of the rect', () {
      expect(border.dimensions, const EdgeInsets.all(2));
      expect(border.getInnerPath(rect).getBounds(), rect);
      expect(border.getOuterPath(rect).getBounds(), rect);
    });

    testWidgets('works as an OutlinedButton shape', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          OutlinedButton(
            style: OutlinedButton.styleFrom(shape: const DottedOutlinedBorder()),
            onPressed: () {},
            child: const Text('x'),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
