// The platform interface packages are transitive dependencies of flutter_dropzone. They are needed here to install a
// test double for the platform singleton.
// ignore_for_file: depend_on_referenced_packages

import 'package:copper_app/screens/design_overview/design_overview_controller.dart';
import 'package:copper_app/screens/design_overview/design_overview_route.dart';
import 'package:copper_app/screens/design_overview/design_overview_view.dart';
import 'package:copper_app/screens/home/home_route.dart';
import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/design_analysis/models/analysis_response.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dropzone_platform_interface/flutter_dropzone_platform_interface.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/http_harness.dart';
import '../../helpers/recording_navigator_observer.dart';
import '../../helpers/token_factory.dart';
import 'components/design_overview_test_support.dart';

/// A [FlutterDropzonePlatform] that builds a plain box instead of a browser platform view, so [HomeRoute] can render.
class _FakeDropzonePlatform extends FlutterDropzonePlatform
    with MockPlatformInterfaceMixin {
  @override
  void init(Map<String, dynamic> params, {required int viewId}) {}

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    PlatformViewCreatedCallback onPlatformViewCreated,
  ) {
    Future<void>.microtask(() => onPlatformViewCreated(1));
    return const SizedBox.expand();
  }
}

void main() {
  late FlutterDropzonePlatform originalDropzone;
  late RecordingNavigatorObserver observer;
  late List<http.Request> requests;
  late KiCadPCBDesign pcbDesign;

  setUp(() {
    originalDropzone = FlutterDropzonePlatform.instance;
    FlutterDropzonePlatform.instance = _FakeDropzonePlatform();
    observer = RecordingNavigatorObserver();
    requests = <http.Request>[];
    pcbDesign = design(
        <dynamic>[
          component('U1', <dynamic>[pad(1, 'VCC')].cast()),
        ].cast(),
        description: 'Initial',)
      ..id = 'design-1';
    AuthenticationService.cachedToken = buildAuthenticationToken();
  });

  tearDown(() {
    FlutterDropzonePlatform.instance = originalDropzone;
    AuthenticationService.cachedToken = null;
  });

  Future<DesignOverviewController> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildTestApp(DesignOverviewRoute(pcbDesign: pcbDesign),
          navigatorObservers: <NavigatorObserver>[observer],),
    );
    await tester.pump();
    return tester
        .state<DesignOverviewController>(find.byType(DesignOverviewRoute));
  }

  Future<void> openDeleteDialog(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete project'));
    await tester.pumpAndSettle();
  }

  group('view', () {
    testWidgets('renders localized strings and the initial description',
        (WidgetTester tester) async {
      await pumpScreen(tester);

      expect(find.byType(DesignOverviewView), findsOneWidget);
      expect(find.text('Copper'), findsOneWidget);
      expect(find.text('Initial'), findsOneWidget);
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      expect(find.text('Analysis Results'), findsNothing);
    });

    testWidgets('menu shows the delete item and toggles closed on a second tap',
        (WidgetTester tester) async {
      await pumpScreen(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.text('Delete project'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.text('Delete project'), findsNothing);
    });
  });

  group('onDeleteDesign', () {
    testWidgets('shows localized dialog text and does nothing on cancel',
        (WidgetTester tester) async {
      await pumpScreen(tester);
      await openDeleteDialog(tester);

      expect(find.text('Are you sure you want to delete this project?'),
          findsOneWidget,);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(requests, isEmpty);
      expect(find.byType(DesignOverviewRoute), findsOneWidget);
    });

    testWidgets('does nothing when the dialog is dismissed without an answer',
        (WidgetTester tester) async {
      await pumpScreen(tester);
      await openDeleteDialog(tester);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(requests, isEmpty);
      expect(find.byType(DesignOverviewRoute), findsOneWidget);
    });

    testWidgets(
        'deletes the design and navigates to the setup screen, then home',
        (WidgetTester tester) async {
      final DesignOverviewController controller = await pumpScreen(tester);

      await withMockClient(
        respondWith('[]'),
        () async {
          controller.onDeleteDesign().ignore();
          await tester.pumpAndSettle();
          await tester.tap(find.text('Delete'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));
        },
        requests: requests,
      );

      expect(requests.first.method, 'DELETE');
      expect(requests.first.url.queryParameters['id'], 'design-1');
      expect(find.byType(DesignOverviewRoute), findsNothing);
      expect(find.byType(HomeRoute), findsOneWidget);
      expect(observer.replaced, isNotEmpty);
    });

    testWidgets('shows a snack bar when the delete request fails',
        (WidgetTester tester) async {
      final DesignOverviewController controller = await pumpScreen(tester);

      await withMockClient(
        respondWith('boom', 500),
        () async {
          controller.onDeleteDesign().ignore();
          await tester.pumpAndSettle();
          await tester.tap(find.text('Delete'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
        },
        requests: requests,
      );

      expect(find.text('Failed to delete the PCB design'), findsOneWidget);
      expect(find.byType(DesignOverviewRoute), findsOneWidget);
    });

    testWidgets('shows a snack bar when no token is cached',
        (WidgetTester tester) async {
      AuthenticationService.cachedToken = null;
      await pumpScreen(tester);
      await openDeleteDialog(tester);

      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Failed to delete the PCB design'), findsOneWidget);
    });
  });

  group('onProjectDescriptionSave', () {
    testWidgets('updates the description and sends it to the backend',
        (WidgetTester tester) async {
      final DesignOverviewController controller = await pumpScreen(tester);

      await tester.enterText(find.byType(TextField).first, 'New description');
      await tester.pump();
      expect(pcbDesign.description, 'New description');

      await withMockClient(
        respondWith('{}'),
        () async {
          await tester.tap(find.byIcon(Icons.save_outlined));
          await tester.pump();
        },
        requests: requests,
      );

      expect(controller.projectDescription, 'New description');
      expect(requests, hasLength(1));
      expect(requests.single.method, 'PUT');
      expect(requests.single.body, contains('"description":"New description"'));
      expect(requests.single.body, contains('"id":"design-1"'));
    });

    testWidgets('does not call the backend when the design has no id',
        (WidgetTester tester) async {
      pcbDesign.id = null;
      final DesignOverviewController controller = await pumpScreen(tester);

      controller.projectDescriptionController.text = 'Local only';
      await withMockClient(
          respondWith('{}'), controller.onProjectDescriptionSave,
          requests: requests,);

      expect(pcbDesign.description, 'Local only');
      expect(requests, isEmpty);
    });
  });

  group('onAnalysisPromptSubmit', () {
    testWidgets('success shows results, records history, and clears the prompt',
        (WidgetTester tester) async {
      final DesignOverviewController controller = await pumpScreen(tester);
      controller.projectAnalysisPromptController.text = 'Check my power rails';

      await withMockClient(
        respondWith('# Looks good'),
        () async {
          controller.onAnalysisPromptSubmit().ignore();
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        },
        requests: requests,
      );

      expect(controller.isAnalyzing, isFalse);
      expect(requests.single.method, 'POST');
      expect(requests.single.body, contains('Check my power rails'));
      expect(find.byType(MarkdownBody), findsOneWidget);
      expect(find.text('Analysis Results'), findsOneWidget);
      expect(find.text('Looks good'), findsOneWidget);

      // Dismiss the modal; the response is added to the history and the field is cleared.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(controller.analysisHistory, hasLength(1));
      expect(controller.analysisHistory.single.prompt, 'Check my power rails');
      expect(controller.projectAnalysisPromptController.text, isEmpty);
      expect(find.text('Check my power rails'), findsOneWidget);
    });

    testWidgets('failure resets isAnalyzing, shows a snackbar, and leaves history untouched',
        (WidgetTester tester) async {
      final DesignOverviewController controller = await pumpScreen(tester);
      controller.projectAnalysisPromptController.text = 'Will fail';

      await withMockClient(respondWith('error', 500), () async {
        await controller.onAnalysisPromptSubmit();
      });
      await tester.pump();

      expect(controller.isAnalyzing, isFalse);
      expect(find.text('Failed to analyze the PCB design'), findsOneWidget);
      expect(controller.analysisHistory, isEmpty);
      expect(controller.projectAnalysisPromptController.text, 'Will fail');
      expect(find.text('Analysis Results'), findsNothing);
    });

    testWidgets('failure without a cached token shows a snackbar before any request',
        (WidgetTester tester) async {
      AuthenticationService.cachedToken = null;
      final DesignOverviewController controller = await pumpScreen(tester);

      await withMockClient(
        respondWith('{}'),
        () async {
          await controller.onAnalysisPromptSubmit();
        },
        requests: requests,
      );
      await tester.pump();

      expect(requests, isEmpty);
      expect(controller.isAnalyzing, isFalse);
      expect(find.text('Failed to analyze the PCB design'), findsOneWidget);
    });
  });

  group('onHistoryItemTap', () {
    testWidgets('opens the analysis results modal for the tapped item',
        (WidgetTester tester) async {
      final DesignOverviewController controller = await pumpScreen(tester);
      controller.analysisHistory.add(
        AnalysisResponse(
            prompt: 'Past prompt',
            responseData: 'Past **answer**',
            receivedTime: DateTime(2024, 1, 2),),
      );
      // ignore: invalid_use_of_protected_member, the test must rebuild the controller's view after adding history.
      controller.setState(() {});
      await tester.pump();

      await tester.tap(find.text('Past prompt'));
      await tester.pumpAndSettle();

      expect(find.byType(MarkdownBody), findsOneWidget);
      expect(find.text('Past answer'), findsOneWidget);
    });
  });

  group('onHome', () {
    testWidgets('tapping the logo navigates through SetupRoute to HomeRoute',
        (tester) async {
      await pumpScreen(tester);

      await withMockClient(
        respondWith('[]'),
        () async {
          await tester.tap(find.text('Copper'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));
        },
        requests: requests,
      );

      expect(find.byType(DesignOverviewRoute), findsNothing);
      expect(find.byType(HomeRoute), findsOneWidget);
    });
  });

  group('helpers', () {
    testWidgets('onHome can be called directly', (WidgetTester tester) async {
      final DesignOverviewController controller = await pumpScreen(tester);

      await withMockClient(respondWith('[]'), () async {
        controller.onHome();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
      });

      expect(find.byType(HomeRoute), findsOneWidget);
    });
  });
}
