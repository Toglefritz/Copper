import 'package:copper_app/components/buttons/primary_cta_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('PrimaryCtaButton shows child and invokes onPressed on tap', (WidgetTester tester) async {
    int taps = 0;
    await tester.pumpWidget(
      buildTestApp(PrimaryCtaButton(onPressed: () => taps++, child: const Text('Go'))),
    );

    expect(find.text('Go'), findsOneWidget);
    await tester.tap(find.byType(PrimaryCtaButton));
    await tester.pump();
    expect(taps, 1);
  });
}
