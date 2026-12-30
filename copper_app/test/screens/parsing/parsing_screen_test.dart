import 'package:copper_app/components/loaders/pulsing_grid_loader.dart';
import 'package:copper_app/screens/design_overview/design_overview_route.dart';
import 'package:copper_app/screens/parsing/parsing_controller.dart';
import 'package:copper_app/screens/parsing/parsing_route.dart';
import 'package:copper_app/screens/parsing/parsing_view.dart';
import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../helpers/app_harness.dart';
import '../../helpers/http_harness.dart';
import '../../helpers/pcb_fixtures.dart';
import '../../helpers/recording_navigator_observer.dart';
import '../../helpers/token_factory.dart';

void main() {
  setUp(() {
    // KiCadPCBParser.parse does not await createCloudDocument, so a cached token and a 201 response keep the
    // background save from raising an unhandled async error.
    AuthenticationService.cachedToken = buildAuthenticationToken();
  });

  tearDown(() {
    AuthenticationService.cachedToken = null;
  });

  testWidgets('route builds a ParsingView with the localized message while parsing', (WidgetTester tester) async {
    final List<http.Request> requests = <http.Request>[];
    await withMockClient<void>(
      respondWith('{"id":"doc-1"}', 201),
      () async {
        await tester.pumpWidget(
          buildTestApp(const ParsingRoute(fileName: 'a.kicad_pcb', fileContents: minimalPcb)),
        );

        expect(tester.state(find.byType(ParsingRoute)), isA<ParsingController>());
        expect(find.byType(ParsingView), findsOneWidget);
        expect(find.byType(PulsingGridLoader), findsOneWidget);
        final AppLocalizations l10n = AppLocalizations.of(tester.element(find.byType(ParsingView)))!;
        expect(find.text(l10n.parsingMessage), findsOneWidget);

        // Let the post-frame navigation and the background save finish.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      },
      requests: requests,
    );

    expect(requests, hasLength(1));
    expect(requests.single.url.path, '/createItem');
  });

  testWidgets('navigates to the DesignOverviewRoute with the parsed design after a successful parse',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final RecordingNavigatorObserver observer = RecordingNavigatorObserver();

    await withMockClient<void>(
      respondWith('{"id":"doc-1"}', 201),
      () async {
        await tester.pumpWidget(
          buildTestApp(
            const ParsingRoute(fileName: 'a.kicad_pcb', fileContents: minimalPcb),
            navigatorObservers: <NavigatorObserver>[observer],
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      },
    );

    expect(observer.replaced, hasLength(1));
    expect(find.byType(ParsingRoute), findsNothing);
    final DesignOverviewRoute route = tester.widget(find.byType(DesignOverviewRoute));
    expect(route.pcbDesign.fileName, 'a.kicad_pcb');
    expect(route.pcbDesign.components, hasLength(1));
  });
}
