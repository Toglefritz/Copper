import 'dart:io';

/// A tiny valid `.kicad_pcb` document: one layer, two nets, and one footprint with two pads.
const String minimalPcb = '''
(kicad_pcb
  (version 20241229)
  (generator "pcbnew")
  (generator_version "9.0")
  (layers
    (0 "F.Cu" signal)
  )
  (net 0 "")
  (net 1 "GND")
  (footprint "R_0603"
    (layer "F.Cu")
    (descr "Resistor 0603")
    (at 10.5 20.25 90)
    (property "Reference" "R1")
    (property "Value" "10k")
    (pad "1" smd rect (net 1 "GND"))
    (pad "2" smd rect (net 0 ""))
  )
)
''';

/// A `.kicad_pcb` document with no layers, nets, or footprints.
const String emptyDesignPcb = '(kicad_pcb (version 20241229))';

/// The path to the example PCB, relative to the `copper_app` directory.
const String examplePcbPath = '../pcb_examples/copper_example_pcb.kicad_pcb';

/// Loads the example PCB file, or returns `null` if it does not exist.
String? loadExamplePcb() {
  final File file = File(examplePcbPath);
  return file.existsSync() ? file.readAsStringSync() : null;
}
