import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';
import 'recording_navigator_observer.dart';

void main() {
  testWidgets('app harness and recording observer work', (WidgetTester tester) async {
    final RecordingNavigatorObserver observer = RecordingNavigatorObserver();
    await tester.pumpWidget(buildTestApp(const Text('hi'), navigatorObservers: <NavigatorObserver>[observer]));
    expect(find.text('hi'), findsOneWidget);
    expect(observer.pushed, isNotEmpty);
  });
}
