import 'package:copper_app/components/loaders/pulsing_grid_loader.dart';
import 'package:copper_app/screens/design_overview/components/analysis_prompt_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';
import 'design_overview_test_support.dart';

void main() {
  Future<TestOverviewController> pumpField(WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        TestOverviewRoute(
          pcbDesign: design(const []),
          builder: (c) => AnalysisPromptField(state: c),
        ),
      ),
    );
    return tester.state<TestOverviewController>(find.byType(TestOverviewRoute));
  }

  testWidgets('shows the localized label and edits the prompt controller',
      (tester) async {
    final TestOverviewController state = await pumpField(tester);
    expect(find.text('Project Analysis'), findsOneWidget);
    expect(find.byType(PulsingGridLoader), findsNothing);

    await tester.enterText(find.byType(TextField), 'check power rails');
    expect(state.projectAnalysisPromptController.text, 'check power rails');
  });

  testWidgets('submits via the icon button and the keyboard action',
      (tester) async {
    final TestOverviewController state = await pumpField(tester);

    await tester.tap(find.byIcon(Icons.done_outline));
    expect(state.submitCount, 1);

    await tester.showKeyboard(find.byType(TextField));
    final TextField field = tester.widget<TextField>(find.byType(TextField));
    field.onSubmitted!('text');
    expect(state.submitCount, 2);
  });

  testWidgets('disables the field and shows a loader while analyzing',
      (tester) async {
    final TestOverviewController state = await pumpField(tester);
    // ignore: invalid_use_of_protected_member, test drives state directly.
    state.setState(() => state.isAnalyzing = true);
    await tester.pump();

    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(find.byType(PulsingGridLoader), findsOneWidget);
    expect(tester.widget<Opacity>(find.byType(Opacity).first).opacity, 0.5);
  });
}
