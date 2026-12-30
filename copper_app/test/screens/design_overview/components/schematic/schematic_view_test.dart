import 'package:copper_app/screens/design_overview/components/schematic/schematic_painter.dart';
import 'package:copper_app/screens/design_overview/components/schematic/schematic_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_harness.dart';
import '../design_overview_test_support.dart';

void main() {
  Future<void> pumpView(WidgetTester tester, int count) async {
    await tester.pumpWidget(
      buildTestApp(
        SingleChildScrollView(
          child: SchematicView(
            components: [
              for (int i = 0; i < count; i++) component('C$i', [pad(1, 'N')]),
            ],
            componentColor: Colors.red,
            connectionColor: Colors.green,
            textColor: Colors.blue,
          ),
        ),
      ),
    );
  }

  CustomPaint schematicPaint(WidgetTester tester) => tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(SchematicView),
          matching: find.byType(CustomPaint),
        ),
      );

  testWidgets('sizes the canvas by rows of five components', (tester) async {
    await pumpView(tester, 6);
    expect(schematicPaint(tester).size.height, 360.0);
    final SchematicPainter painter =
        schematicPaint(tester).painter! as SchematicPainter;
    expect(painter.components, hasLength(6));
    expect(painter.componentColor, Colors.red);
    expect(painter.connectionColor, Colors.green);
    expect(painter.textColor, Colors.blue);
  });

  testWidgets('has zero height with no components', (tester) async {
    await pumpView(tester, 0);
    expect(schematicPaint(tester).size.height, 0.0);
  });
}
