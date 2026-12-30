import 'package:copper_app/extensions/date_time_extensions.dart';
import 'package:copper_app/screens/design_overview/components/analysis_history_container.dart';
import 'package:copper_app/services/design_analysis/models/analysis_response.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';
import 'design_overview_test_support.dart';

void main() {
  Future<TestOverviewController> pumpHistory(
    WidgetTester tester,
    List<AnalysisResponse> items,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        TestOverviewRoute(
          pcbDesign: design(const []),
          builder: (c) =>
              SingleChildScrollView(child: AnalysisHistoryContainer(state: c)),
        ),
      ),
    );
    final TestOverviewController state =
        tester.state<TestOverviewController>(find.byType(TestOverviewRoute));
    state.analysisHistory.addAll(items);
    // ignore: invalid_use_of_protected_member, test drives state directly.
    state.setState(() {});
    await tester.pump();
    return state;
  }

  testWidgets('shows localized title and no items when history is empty',
      (tester) async {
    await pumpHistory(tester, []);
    expect(find.text('Analysis Results'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('lists items with timestamp and prompt, and reports taps',
      (tester) async {
    final AnalysisResponse a = AnalysisResponse(
      prompt: 'first prompt',
      responseData: 'r1',
      receivedTime: DateTime(2024, 3, 5, 14, 7),
    );
    final AnalysisResponse b = AnalysisResponse(
      prompt: 'second prompt',
      responseData: 'r2',
      receivedTime: DateTime(2024, 3, 6, 9, 30),
    );
    final TestOverviewController state = await pumpHistory(tester, [a, b]);

    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text(a.timestamp.formattedDateTime), findsOneWidget);
    expect(find.text('second prompt'), findsOneWidget);

    await tester.tap(find.text('second prompt'));
    await tester.pump();
    expect(state.tappedItems, [b]);
  });

  testWidgets('truncates prompts longer than 256 characters', (tester) async {
    final String longPrompt = 'x' * 300;
    await pumpHistory(
      tester,
      [AnalysisResponse(prompt: longPrompt, responseData: 'r')],
    );
    expect(find.text('${'x' * 256}...'), findsOneWidget);
    expect(find.text(longPrompt), findsNothing);
  });
}
