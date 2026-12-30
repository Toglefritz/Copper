import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/design_analysis/design_analysis_service.dart';
import 'package:copper_app/services/design_analysis/models/analysis_response.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:flutter_test/flutter_test.dart'
    show equals, expect, setUp, tearDown;
import 'package:http/http.dart' as http;
import 'package:kiri_check/kiri_check.dart';

import '../helpers/http_harness.dart';
import '../helpers/token_factory.dart';

const int _iterations = 100;

/// Arbitrary strings with ASCII, BMP, and supplementary-plane characters (lone surrogates excluded because they
/// cannot survive UTF-8 encoding).
Arbitrary<String> _unicodeString() => list(
      oneOf(<Arbitrary<dynamic>>[
        integer(min: 0x20, max: 0x7E),
        integer(min: 0xA0, max: 0xD7FF),
        integer(min: 0xE000, max: 0xFFFD),
        integer(min: 0x10000, max: 0x10FFFF),
      ]),
      maxLength: 40,
    ).map((List<dynamic> runes) => String.fromCharCodes(runes.cast<int>()));

KiCadPCBDesign _design() => KiCadPCBDesign(
      fileName: 'board.kicad_pcb',
      version: '20241229',
      generator: 'pcbnew',
      generatorVersion: '9.0',
      layers: const [],
      components: const [],
      nets: const [],
    );

void main() {
  final DesignAnalysisService service = DesignAnalysisService();

  setUp(() {
    AuthenticationService.cachedToken = buildAuthenticationToken();
  });

  tearDown(() {
    AuthenticationService.cachedToken = null;
  });

  // Feature: copper_app_tests, Property 5: Analysis response body is returned unchanged
  // **Validates: Requirements 4.2, 4.5**
  property('Analysis response body is returned unchanged', () {
    forAll(
      combine2(_unicodeString(), _unicodeString()),
      ((String, String) t) async {
        final String body = t.$1;
        final String query = t.$2;
        final AnalysisResponse response =
            await withMockClient<AnalysisResponse>(
          // `http.Response` encodes a String body as latin1 unless a charset is given, so declare utf-8 to let
          // arbitrary unicode round-trip through `response.body`.
          (http.Request request) => http.Response(
            body,
            200,
            headers: <String, String>{
              'content-type': 'text/plain; charset=utf-8',
            },
          ),
          () =>
              service.analyzePCBDesign(pcbDesign: _design(), userQuery: query),
        );

        expect(response.responseData, equals(body));
        expect(response.prompt, equals(query));
      },
      maxExamples: _iterations,
    );
  });
}
