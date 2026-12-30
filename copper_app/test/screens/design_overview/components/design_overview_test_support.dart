import 'package:copper_app/screens/design_overview/design_overview_controller.dart';
import 'package:copper_app/screens/design_overview/design_overview_route.dart';
import 'package:copper_app/services/design_analysis/models/analysis_response.dart';
import 'package:copper_app/services/kicad_parser/kicad_component_pad.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component_position.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter/widgets.dart';

/// A [DesignOverviewController] that renders [builder] instead of the full view and records callback invocations
/// instead of calling network services.
class TestOverviewController extends DesignOverviewController {
  /// Builds the widget under test from the controller.
  late Widget Function(DesignOverviewController) builder;

  /// The number of times [onAnalysisPromptSubmit] was invoked.
  int submitCount = 0;

  /// The analysis responses passed to [onHistoryItemTap].
  final List<AnalysisResponse> tappedItems = <AnalysisResponse>[];

  @override
  Future<void> onAnalysisPromptSubmit() async {
    submitCount++;
  }

  @override
  void onHistoryItemTap(AnalysisResponse analysisResponse) {
    tappedItems.add(analysisResponse);
  }

  @override
  Widget build(BuildContext context) => builder(this);
}

/// A route whose state is a [TestOverviewController].
class TestOverviewRoute extends DesignOverviewRoute {
  /// Creates a route that renders the widget produced by [builder].
  const TestOverviewRoute({
    required super.pcbDesign,
    required this.builder,
    super.key,
  });

  /// Builds the widget under test.
  final Widget Function(DesignOverviewController) builder;

  @override
  State<DesignOverviewRoute> createState() =>
      // ignore: no_logic_in_create_state, the test controller needs the builder to render the widget under test.
      TestOverviewController()..builder = builder;
}

/// Creates a pad connected to a net named [net] (or no net when `null`).
KiCadComponentPad pad(int code, String? net, {int netCode = 1}) =>
    KiCadComponentPad(
      code: code,
      type: 'smd',
      net: net == null ? null : KiCadPCBNet(code: netCode, name: net),
    );

/// Creates a component with the given [pads].
KiCadPCBComponent component(
  String name,
  List<KiCadComponentPad> pads, {
  String? description,
}) =>
    KiCadPCBComponent(
      name: name,
      position: KiCadPCBComponentPosition(x: 0, y: 0, rotation: 0),
      layer: null,
      pads: pads,
      description: description,
    );

/// Creates a design containing [components].
KiCadPCBDesign design(
  List<KiCadPCBComponent> components, {
  String fileName = 'board.kicad_pcb',
  String? description,
}) =>
    KiCadPCBDesign(
      fileName: fileName,
      version: '20241229',
      generator: 'pcbnew',
      generatorVersion: '9.0',
      layers: const [],
      components: components,
      nets: const [],
      description: description,
    );

/// Creates a pad whose net has the given [netCode] but no name.
KiCadComponentPad padWithUnnamedNet(int netCode) => KiCadComponentPad(
      code: 1,
      type: 'smd',
      net: KiCadPCBNet(code: netCode, name: null),
    );
