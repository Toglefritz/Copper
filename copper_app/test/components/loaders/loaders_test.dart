import 'package:copper_app/components/loaders/delay_tween.dart';
import 'package:copper_app/components/loaders/pulsing_grid_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('DelayTween', () {
    test('lerp follows shifted sine mapped to [begin, end]', () {
      final DelayTween tween = DelayTween(begin: 0, end: 10, delay: 0.25);
      expect(tween.lerp(0.25), closeTo(5, 1e-9));
      expect(tween.lerp(0.5), closeTo(10, 1e-9));
      expect(tween.lerp(0), closeTo(0, 1e-9));
    });

    test('evaluate uses the animation value', () {
      final DelayTween tween = DelayTween(begin: 0, end: 1, delay: 0);
      final AnimationController controller = AnimationController(vsync: const TestVSync(), value: 0.25);
      addTearDown(controller.dispose);
      expect(tween.evaluate(controller), closeTo(1, 1e-9));
    });
  });

  group('PulsingGridLoader', () {
    testWidgets('animates over several frames with a color and disposes', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp(const PulsingGridLoader(color: Colors.red)));
      expect(
        find.descendant(of: find.byType(PulsingGridLoader), matching: find.byType(ScaleTransition)),
        findsNWidgets(9),
      );

      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      await tester.pumpWidget(buildTestApp(const SizedBox()));
      expect(find.byType(PulsingGridLoader), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('uses itemBuilder when given and boxShape otherwise', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(PulsingGridLoader(itemBuilder: (BuildContext c, int i) => Text('i$i'))),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('i0'), findsOneWidget);
      expect(find.text('i8'), findsOneWidget);

      await tester.pumpWidget(
        buildTestApp(const PulsingGridLoader(color: Colors.blue, boxShape: BoxShape.rectangle)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      final DecoratedBox box = tester.widget<DecoratedBox>(find.byType(DecoratedBox).first);
      expect((box.decoration as BoxDecoration).shape, BoxShape.rectangle);
    });

    testWidgets('does not dispose an externally supplied controller', (WidgetTester tester) async {
      final AnimationController controller = AnimationController(
        vsync: tester,
        duration: const Duration(seconds: 1),
      );
      await tester.pumpWidget(buildTestApp(PulsingGridLoader(color: Colors.green, controller: controller)));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(buildTestApp(const SizedBox()));
      controller
        ..stop()
        ..dispose();
    });
  });
}
