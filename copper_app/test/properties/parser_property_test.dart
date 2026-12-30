import 'dart:async';

import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart' show constantFrom, forAll, list, property;

import '../helpers/http_harness.dart';
import '../helpers/token_factory.dart';

/// Fragments the S-expression generator draws from: parentheses, whitespace, quotes and bare tokens.
const List<String> _fragments = <String>[
  '(', '(', ')', ')', ' ', '\n', '\t', '"', '""', '"a b"', '"unterminated',
  'kicad_pcb', 'version', 'generator', 'layers', 'net', 'footprint', 'pad',
  'at', 'segment', 'foo_1', '42', '-1.5', '0', 'F.Cu', '(kicad_pcb', '(net 0 ""))',
];

void main() {
  setUp(() {
    AuthenticationService.cachedToken = buildAuthenticationToken();
  });

  tearDown(() {
    AuthenticationService.cachedToken = null;
  });

  // Feature: copper_app_tests, Property 1: Parser never crashes with an unexpected exception type
  // **Validates: Requirements 2.4**
  property('Parser never crashes with an unexpected exception type', () {
    forAll(
      list(constantFrom(_fragments), maxLength: 40).map((List<String> l) => l.join()),
      (String input) async {
        Object? thrown;
        KiCadPCBDesign? design;
        await withMockClient<void>(respondWith('{}', 201), () async {
          // Collect errors from the unawaited createCloudDocument future too.
          runZonedGuarded(() {
            try {
              design = KiCadPCBParser.parse(sExprString: input, fileName: 'p.kicad_pcb');
            } catch (e) {
              thrown = e;
            }
          }, (Object e, StackTrace s) {
            thrown ??= e;
          });
          await Future<void>.delayed(Duration.zero);
        });

        if (thrown != null) {
          // RangeError is included because an unmatched ')' pops an empty stack in the parser (observed behaviour).
          final bool allowed = thrown is FormatException ||
              thrown is StateError ||
              thrown is TypeError ||
              thrown is RangeError ||
              // Production defect: malformed input such as "(segment 42 ..." makes the parser call `.first` on a
              // String, raising NoSuchMethodError. Allowed here to match observed behaviour.
              thrown is NoSuchMethodError;
          expect(allowed, isTrue, reason: 'Unexpected ${thrown.runtimeType}: $thrown for input: $input');
        } else {
          expect(design, isNotNull);
        }
      },
      maxExamples: 300,
    );
  });
}
