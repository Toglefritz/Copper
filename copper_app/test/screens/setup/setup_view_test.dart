import 'package:copper_app/components/loaders/pulsing_grid_loader.dart';
import 'package:copper_app/screens/setup/setup_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('SetupView shows a centered pulsing grid loader in the on-primary color', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(const SetupView()));

    final PulsingGridLoader loader = tester.widget<PulsingGridLoader>(find.byType(PulsingGridLoader));
    final BuildContext context = tester.element(find.byType(SetupView));
    expect(loader.color, Theme.of(context).colorScheme.onPrimary);
    expect(find.descendant(of: find.byType(Center), matching: find.byType(PulsingGridLoader)), findsOneWidget);

    // Dispose the looping animation before the test ends.
    await tester.pumpWidget(const SizedBox());
  });
}
