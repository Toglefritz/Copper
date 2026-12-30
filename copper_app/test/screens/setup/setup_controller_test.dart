// The platform interface packages are transitive dependencies of flutter_dropzone. They are needed here to install a
// test double for the platform singleton.
// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:copper_app/screens/home/home_route.dart';
import 'package:copper_app/screens/setup/setup_route.dart';
import 'package:copper_app/screens/setup/setup_view.dart';
import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dropzone_platform_interface/flutter_dropzone_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/http_harness.dart';
import '../../helpers/recording_navigator_observer.dart';
import '../../helpers/token_factory.dart';

/// A [FlutterDropzonePlatform] that builds a plain box instead of a browser platform view, so [HomeRoute] can render.
class _FakeDropzonePlatform extends FlutterDropzonePlatform with MockPlatformInterfaceMixin {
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

KiCadPCBDesign _design() => KiCadPCBDesign(
      fileName: 'board.kicad_pcb',
      version: '20241229',
      generator: 'pcbnew',
      generatorVersion: '9.0',
      layers: <KiCadPCBLayer>[],
      components: <KiCadPCBComponent>[],
      nets: <KiCadPCBNet>[],
    );

void main() {
  late FlutterDropzonePlatform originalDropzone;
  late RecordingNavigatorObserver observer;

  setUp(() {
    originalDropzone = FlutterDropzonePlatform.instance;
    FlutterDropzonePlatform.instance = _FakeDropzonePlatform();
    observer = RecordingNavigatorObserver();
  });

  tearDown(() {
    FlutterDropzonePlatform.instance = originalDropzone;
    AuthenticationService.cachedToken = null;
  });

  /// Pumps the [SetupRoute] under [handler] and returns the [HomeRoute] it navigated to.
  Future<HomeRoute> pumpSetup(WidgetTester tester, MockHandler handler) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await withMockClient(handler, () async {
      await tester.pumpWidget(buildTestApp(const SetupRoute(), navigatorObservers: <NavigatorObserver>[observer]));
      expect(find.byType(SetupView), findsOneWidget);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    });
    expect(observer.replaced, hasLength(1));
    expect(find.byType(SetupRoute), findsNothing);
    return tester.widget<HomeRoute>(find.byType(HomeRoute));
  }

  testWidgets('navigates to HomeRoute with the designs when getDesigns succeeds', (WidgetTester tester) async {
    AuthenticationService.cachedToken = buildAuthenticationToken();

    final HomeRoute home = await pumpSetup(tester, respondWith(json.encode(<dynamic>[_design().toJson()])));

    expect(home.designs, hasLength(1));
    expect(home.designs.single.fileName, 'board.kicad_pcb');
  });

  testWidgets('navigates to HomeRoute with an empty list when no token is cached', (WidgetTester tester) async {
    final List<dynamic> requests = <dynamic>[];
    final HomeRoute home = await pumpSetup(tester, (request) {
      requests.add(request);
      return respondWith('[]')(request);
    });

    expect(home.designs, isEmpty);
    expect(requests, isEmpty);
  });

  testWidgets('navigates to HomeRoute with an empty list when getDesigns returns non-200', (WidgetTester tester) async {
    AuthenticationService.cachedToken = buildAuthenticationToken();

    final HomeRoute home = await pumpSetup(tester, respondWith('error', 500));

    expect(home.designs, isEmpty);
  });
}
