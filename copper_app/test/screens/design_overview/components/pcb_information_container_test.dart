import 'package:copper_app/screens/design_overview/components/components_table.dart';
import 'package:copper_app/screens/design_overview/components/pcb_information_container.dart';
import 'package:copper_app/screens/design_overview/components/schematic/schematic_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';
import 'design_overview_test_support.dart';

void main() {
  testWidgets('shows localized section titles, file name, table and schematic',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      buildTestApp(
        TestOverviewRoute(
          pcbDesign: design(
            [
              component('R1', [pad(1, 'GND'), pad(2, 'VCC')]),
            ],
            fileName: 'my_board.kicad_pcb',
          ),
          builder: (c) =>
              SingleChildScrollView(child: PcbInformationContainer(state: c)),
        ),
      ),
    );

    expect(find.text('File Name'), findsOneWidget);
    expect(find.text('my_board.kicad_pcb'), findsOneWidget);
    // "Components" appears as the section title and as a table header.
    expect(find.text('Components'), findsNWidgets(2));
    expect(find.text('Connections'), findsOneWidget);
    expect(find.byType(ComponentsTable), findsOneWidget);
    expect(find.byType(SchematicView), findsOneWidget);
    expect(find.text('R1'), findsOneWidget);
  });
}
