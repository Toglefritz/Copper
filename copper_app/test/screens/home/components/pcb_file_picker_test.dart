// The platform interface packages are transitive dependencies of file_picker and flutter_dropzone. They are needed
// here to install test doubles for the platform singletons.
// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:copper_app/screens/home/components/pcb_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dropzone/flutter_dropzone.dart';
import 'package:flutter_dropzone_platform_interface/flutter_dropzone_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../../helpers/app_harness.dart';

/// A [FilePicker] that returns a preset result and records the arguments it was called with.
class _FakeFilePicker extends FilePicker with MockPlatformInterfaceMixin {
  _FakeFilePicker(this.result);

  final FilePickerResult? result;
  FileType? lastType;
  List<String>? lastAllowedExtensions;
  int calls = 0;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    calls++;
    lastType = type;
    lastAllowedExtensions = allowedExtensions;
    return result;
  }
}

/// A [DropzoneFileInterface] with fixed values.
class _FakeDropzoneFile implements DropzoneFileInterface {
  @override
  String get name => 'board.kicad_pcb';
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

/// A [FlutterDropzonePlatform] that builds a plain box instead of a browser platform view.
class _FakeDropzonePlatform extends FlutterDropzonePlatform
    with MockPlatformInterfaceMixin {
  int initCalls = 0;

  @override
  void init(Map<String, dynamic> params, {required int viewId}) => initCalls++;

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    PlatformViewCreatedCallback onPlatformViewCreated,
  ) {
    scheduleMicrotask(() => onPlatformViewCreated(1));
    return const SizedBox.expand(key: Key('fake-dropzone'));
  }
}

/// Values recorded by the callbacks of a pumped [PCBFilePicker].
class _PickerResult {
  _PickerResult(this.selected, this.controllers, this.dropped);

  final List<PlatformFile> selected;
  final List<DropzoneViewController> controllers;
  final List<DropzoneFileInterface> dropped;
}

void main() {
  late FlutterDropzonePlatform originalDropzone;
  late _FakeDropzonePlatform dropzone;

  setUp(() {
    originalDropzone = FlutterDropzonePlatform.instance;
    dropzone = _FakeDropzonePlatform();
    FlutterDropzonePlatform.instance = dropzone;
  });

  tearDown(() {
    FlutterDropzonePlatform.instance = originalDropzone;
  });

  Future<_PickerResult> pumpPicker(WidgetTester tester) async {
    final selected = <PlatformFile>[];
    final controllers = <DropzoneViewController>[];
    final dropped = <DropzoneFileInterface>[];
    // A wide surface keeps the prompt text on one line so the 175px tall box does not overflow.
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildTestApp(
        PCBFilePicker(
          onFileSelected: selected.add,
          onDropzoneViewCreated: controllers.add,
          onDropFile: dropped.add,
        ),
      ),
    );
    await tester.pump();
    return _PickerResult(selected, controllers, dropped);
  }

  testWidgets('renders the localized prompt and the dropzone view',
      (tester) async {
    await pumpPicker(tester);

    expect(
      find.text('Browse or drag and drop a .kicad_pcb file here'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.file_upload), findsOneWidget);
    expect(find.byKey(const Key('fake-dropzone')), findsOneWidget);
  });

  testWidgets('creating the dropzone view reports its controller',
      (tester) async {
    final result = await pumpPicker(tester);

    expect(result.controllers, hasLength(1));
    expect(dropzone.initCalls, 1);
  });

  testWidgets(
      'tapping opens the picker for kicad_pcb files and reports the selected file',
      (tester) async {
    final file = PlatformFile(
      name: 'board.kicad_pcb',
      size: 10,
      path: '/tmp/board.kicad_pcb',
    );
    final picker = _FakeFilePicker(FilePickerResult([file]));
    FilePicker.platform = picker;
    final result = await pumpPicker(tester);

    await tester.tap(find.byIcon(Icons.file_upload));
    await tester.pump();

    expect(picker.lastType, FileType.custom);
    expect(picker.lastAllowedExtensions, ['kicad_pcb']);
    expect(result.selected, [file]);
  });

  testWidgets('cancelling the picker does not report a file', (tester) async {
    final picker = _FakeFilePicker(null);
    FilePicker.platform = picker;
    final result = await pumpPicker(tester);

    await tester.tap(find.byIcon(Icons.file_upload));
    await tester.pump();

    expect(picker.calls, 1);
    expect(result.selected, isEmpty);
  });

  testWidgets('a picked file without a path is ignored', (tester) async {
    final picker = _FakeFilePicker(
      FilePickerResult([PlatformFile(name: 'board.kicad_pcb', size: 10)]),
    );
    FilePicker.platform = picker;
    final result = await pumpPicker(tester);

    await tester.tap(find.byIcon(Icons.file_upload));
    await tester.pump();

    expect(result.selected, isEmpty);
  });

  testWidgets('dropping a file onto the dropzone calls onDropFile',
      (tester) async {
    final result = await pumpPicker(tester);
    final file = _FakeDropzoneFile();

    dropzone.events.add(DropzoneDropFileEvent(1, file));
    await tester.pump();

    expect(result.dropped, [file]);
  });
}
