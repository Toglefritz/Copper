// The platform interface packages are transitive dependencies of flutter_dropzone. They are needed here to install a
// test double for the platform singleton.
// ignore_for_file: depend_on_referenced_packages

import 'dart:async';
import 'dart:convert';

import 'package:copper_app/screens/design_overview/design_overview_route.dart';
import 'package:copper_app/screens/home/home_controller.dart';
import 'package:copper_app/screens/home/home_route.dart';
import 'package:copper_app/screens/home/home_view.dart';
import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dropzone/flutter_dropzone.dart';
import 'package:flutter_dropzone_platform_interface/flutter_dropzone_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/http_harness.dart';
import '../../helpers/pcb_fixtures.dart';
import '../../helpers/recording_navigator_observer.dart';
import '../../helpers/token_factory.dart';

/// A [FlutterDropzonePlatform] that builds a plain box instead of a browser platform view.
class _FakeDropzonePlatform extends FlutterDropzonePlatform with MockPlatformInterfaceMixin {
  @override
  void init(Map<String, dynamic> params, {required int viewId}) {}

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    PlatformViewCreatedCallback onPlatformViewCreated,
  ) {
    scheduleMicrotask(() => onPlatformViewCreated(1));
    return const SizedBox.expand();
  }
}

/// A [DropzoneFileInterface] with a fixed name.
class _FakeDropzoneFile implements DropzoneFileInterface {
  _FakeDropzoneFile(this.name);

  @override
  final String name;
  @override
  String get type => '';
  @override
  int get size => 10;
  @override
  int get lastModified => 0;
  @override
  String get webkitRelativePath => '';
  @override
  Object getNative() => this;
}

/// A [DropzoneViewController] that serves file names and data from the file it is given.
class _FakeDropzoneViewController implements DropzoneViewController {
  _FakeDropzoneViewController(this.data);

  final Uint8List data;
  int dataCalls = 0;

  @override
  Future<String> getFilename(DropzoneFileInterface file) async => file.name;

  @override
  Future<Uint8List> getFileData(DropzoneFileInterface file) async {
    dataCalls++;
    return data;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

KiCadPCBDesign _design(String fileName) => KiCadPCBDesign(
      fileName: fileName,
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
    SharedPreferences.setMockInitialValues(<String, Object>{'refresh_token': 'abc'});
    AuthenticationService.cachedToken = buildAuthenticationToken();
  });

  tearDown(() {
    FlutterDropzonePlatform.instance = originalDropzone;
    AuthenticationService.cachedToken = null;
  });

  Future<HomeController> pumpHome(WidgetTester tester,
      {List<KiCadPCBDesign> designs = const <KiCadPCBDesign>[],}) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildTestApp(HomeRoute(designs: designs), navigatorObservers: <NavigatorObserver>[observer]),
    );
    await tester.pump();
    return tester.state<HomeController>(find.byType(HomeRoute));
  }

  testWidgets('route creates a HomeController that builds a HomeView', (WidgetTester tester) async {
    final HomeController controller = await pumpHome(tester);

    expect(controller, isA<HomeController>());
    expect(find.byType(HomeView), findsOneWidget);
    expect(controller.widget.designs, isEmpty);
  });

  testWidgets('view renders localized strings and hides the projects list when there are no designs',
      (WidgetTester tester) async {
    await pumpHome(tester);

    expect(find.text('Copper'), findsOneWidget);
    expect(find.text('Past Projects'), findsNothing);
    expect(find.byType(Chip), findsNothing);
    expect(find.text('Logout'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    expect(find.text('Logout'), findsOneWidget);

    // Tapping the icon again closes the menu.
    await tester.tap(find.byIcon(Icons.more_vert), warnIfMissed: false);
    await tester.pump();
  });

  testWidgets('view lists past projects as chips', (WidgetTester tester) async {
    await pumpHome(tester, designs: <KiCadPCBDesign>[_design('a.kicad_pcb'), _design('b.kicad_pcb')]);

    expect(find.text('Past Projects'), findsOneWidget);
    expect(find.byType(Chip), findsNWidgets(2));
    expect(find.text('a.kicad_pcb'), findsOneWidget);
    expect(find.text('b.kicad_pcb'), findsOneWidget);
  });

  testWidgets('handleFileSelected navigates to the ParsingRoute with the file contents', (WidgetTester tester) async {
    final HomeController controller = await pumpHome(tester);

    await withMockClient<void>(respondWith('{"id":"doc-1"}', 201), () async {
      await controller.handleFileSelected(
        PlatformFile(
            name: 'board.kicad_pcb', size: minimalPcb.length, bytes: Uint8List.fromList(utf8.encode(minimalPcb)),),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    });

    expect(observer.replaced, isNotEmpty);
    expect(find.byType(HomeRoute), findsNothing);
  });

  testWidgets('handleDropFile navigates to the ParsingRoute for a .kicad_pcb file', (WidgetTester tester) async {
    final HomeController controller = await pumpHome(tester);
    final _FakeDropzoneViewController dropzoneController =
        _FakeDropzoneViewController(Uint8List.fromList(utf8.encode(minimalPcb)));
    controller.dropzoneViewController = dropzoneController;

    await withMockClient<void>(respondWith('{"id":"doc-1"}', 201), () async {
      await controller.handleDropFile(_FakeDropzoneFile('board.kicad_pcb'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      // The ParsingRoute parses the dropped contents and hands the design to the DesignOverviewRoute.
      expect(find.byType(DesignOverviewRoute), findsOneWidget);
      expect(
          tester.widget<DesignOverviewRoute>(find.byType(DesignOverviewRoute)).pcbDesign.fileName, 'board.kicad_pcb',);
    });

    expect(dropzoneController.dataCalls, 1);
  });

  testWidgets('handleDropFile shows the snack bar for an unsupported extension', (WidgetTester tester) async {
    final HomeController controller = await pumpHome(tester);
    final _FakeDropzoneViewController dropzoneController = _FakeDropzoneViewController(Uint8List(0));
    controller.dropzoneViewController = dropzoneController;

    await controller.handleDropFile(_FakeDropzoneFile('notes.txt'));
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('Unsupported file format'), findsOneWidget);
    expect(dropzoneController.dataCalls, 0);
    expect(observer.replaced, isEmpty);
    expect(find.byType(HomeRoute), findsOneWidget);
  });

  testWidgets('handleDropFile does nothing for an unsupported file once the screen is unmounted',
      (WidgetTester tester) async {
    final HomeController controller = await pumpHome(tester);
    controller.dropzoneViewController = _FakeDropzoneViewController(Uint8List(0));
    final Future<void> pending = controller.handleDropFile(_FakeDropzoneFile('notes.txt'));

    await tester.pumpWidget(const SizedBox());
    await pending;

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('onProjectSelected navigates to the DesignOverviewRoute', (WidgetTester tester) async {
    final KiCadPCBDesign design = _design('a.kicad_pcb');
    await pumpHome(tester, designs: <KiCadPCBDesign>[design]);

    await tester.tap(find.text('a.kicad_pcb'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(DesignOverviewRoute), findsOneWidget);
    expect(tester.widget<DesignOverviewRoute>(find.byType(DesignOverviewRoute)).pcbDesign, same(design));
    expect(find.byType(HomeRoute), findsNothing);
  });

  testWidgets('onLogout emits null on the auth stream and clears the refresh token', (WidgetTester tester) async {
    final HomeController controller = await pumpHome(tester);
    final Future<dynamic> emitted = AuthenticationService.authStateChanges.first;

    await tester.runAsync(() async {
      controller.onLogout();
      expect(await emitted.timeout(const Duration(seconds: 5)), isNull);
    });

    expect(AuthenticationService.cachedToken, isNull);
    expect((await SharedPreferences.getInstance()).getString('refresh_token'), isNull);
  });
}
