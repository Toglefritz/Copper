import 'package:copper_app/screens/design_overview/components/project_description_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';
import 'design_overview_test_support.dart';

void main() {
  Future<TestOverviewController> pumpField(
    WidgetTester tester, {
    String? description,
  }) async {
    await tester.pumpWidget(
      buildTestApp(
        TestOverviewRoute(
          pcbDesign: design(const [], description: description),
          builder: (c) => ProjectDescriptionField(state: c),
        ),
      ),
    );
    return tester.state<TestOverviewController>(find.byType(TestOverviewRoute));
  }

  testWidgets('shows localized label and placeholder when description is empty',
      (tester) async {
    await pumpField(tester);
    expect(find.text('Project Description'), findsOneWidget);
    expect(find.text('Enter a description'), findsOneWidget);
  });

  testWidgets('typing updates the description and hides the placeholder',
      (tester) async {
    final TestOverviewController state = await pumpField(tester);
    await tester.enterText(find.byType(TextField), 'A power supply');
    await tester.pump();

    expect(state.projectDescription, 'A power supply');
    expect(find.text('Enter a description'), findsNothing);
  });

  testWidgets('hides the placeholder when a description already exists',
      (tester) async {
    await pumpField(tester, description: 'Existing');
    expect(find.text('Enter a description'), findsNothing);
    expect(find.text('Existing'), findsOneWidget);
  });

  testWidgets('tapping save copies the field text into the design description',
      (tester) async {
    final TestOverviewController state = await pumpField(tester);
    state.projectDescriptionController.text = 'Saved text';
    await tester.tap(find.byIcon(Icons.save_outlined));
    await tester.pump();

    // The design has no id, so no database call is made.
    expect(state.projectDescription, 'Saved text');
  });
}
