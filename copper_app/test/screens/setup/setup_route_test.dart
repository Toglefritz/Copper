import 'package:copper_app/screens/setup/setup_controller.dart';
import 'package:copper_app/screens/setup/setup_route.dart';
import 'package:copper_app/screens/setup/setup_view.dart';
import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/http_harness.dart';

void main() {
  tearDown(() {
    AuthenticationService.cachedToken = null;
  });

  testWidgets('SetupRoute creates a SetupController that builds the SetupView', (WidgetTester tester) async {
    await withMockClient(respondWith('[]'), () async {
      await tester.pumpWidget(buildTestApp(const SetupRoute()));
      expect(tester.state(find.byType(SetupRoute)), isA<SetupController>());
      expect(find.byType(SetupView), findsOneWidget);
      await tester.pump();
    });
  });
}
