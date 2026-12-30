import 'package:copper_app/screens/design_overview/components/components_table.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';
import 'design_overview_test_support.dart';

void main() {
  Future<void> pumpTable(
    WidgetTester tester,
    List<KiCadPCBComponent> components,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        TestOverviewRoute(
          pcbDesign: design(components),
          builder: (c) =>
              SingleChildScrollView(child: ComponentsTable(state: c)),
        ),
      ),
    );
  }

  testWidgets('shows localized headers and only the header row when empty',
      (tester) async {
    await pumpTable(tester, []);
    expect(find.text('Components'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Pads'), findsOneWidget);
    expect(tester.widget<Table>(find.byType(Table)).children, hasLength(1));
  });

  testWidgets('renders components, sanitized descriptions, and pad net names',
      (tester) async {
    await pumpTable(tester, [
      component(
        'R1',
        [pad(1, 'GND'), pad(2, 'VCC')],
        description: r'Resistor\nSMD',
      ),
      component('C1', [pad(1, 'GND')]),
      component('U1', [pad(1, null)]),
      component('J1', [pad(1, '')]),
    ]);

    expect(find.text('R1'), findsOneWidget);
    expect(find.text('Resistor\nSMD'), findsOneWidget);
    expect(find.text('GND'), findsNWidgets(2));
    expect(find.text('VCC'), findsOneWidget);
    // C1 has no description, U1 / J1 have no named net and are filtered out.
    expect(find.text('C1'), findsOneWidget);
    expect(find.text('U1'), findsNothing);
    expect(find.text('J1'), findsNothing);
  });

  testWidgets('falls back to the net code when a pad net has no name',
      (tester) async {
    await pumpTable(tester, [
      component('Q1', [pad(1, 'SIG'), padWithUnnamedNet(7)]),
    ]);
    expect(find.text('7'), findsOneWidget);
  });
}
