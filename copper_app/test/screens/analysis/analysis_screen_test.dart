import 'package:copper_app/components/loaders/pulsing_grid_loader.dart';
import 'package:copper_app/screens/analysis/analysis_controller.dart';
import 'package:copper_app/screens/analysis/analysis_route.dart';
import 'package:copper_app/screens/analysis/analysis_view.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_component.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_layer.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_net.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('route creates an AnalysisController that builds an AnalysisView with the localized message',
      (WidgetTester tester) async {
    final KiCadPCBDesign design = _design();

    await tester.pumpWidget(buildTestApp(AnalysisRoute(pcbDesign: design)));
    await tester.pump();

    expect(tester.state(find.byType(AnalysisRoute)), isA<AnalysisController>());
    expect(find.byType(AnalysisView), findsOneWidget);
    expect(find.byType(PulsingGridLoader), findsOneWidget);
    final AppLocalizations l10n = AppLocalizations.of(tester.element(find.byType(AnalysisView)))!;
    expect(find.text(l10n.analysisMessage), findsOneWidget);
  });
}

KiCadPCBDesign _design() {
  return KiCadPCBDesign(
    fileName: 'test.kicad_pcb',
    version: '1',
    generator: 'pcbnew',
    generatorVersion: '9.0',
    layers: const <KiCadPCBLayer>[],
    components: const <KiCadPCBComponent>[],
    nets: const <KiCadPCBNet>[],
  );
}
