import 'dart:convert';

import 'package:copper_app/services/authentication/authentication_service.dart';
import 'package:copper_app/services/design_analysis/design_analysis_service.dart';
import 'package:copper_app/services/design_analysis/models/analysis_response.dart';
import 'package:copper_app/services/kicad_parser/kicad_pcb_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../helpers/http_harness.dart';
import '../../helpers/token_factory.dart';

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
  late List<http.Request> requests;
  late String rawToken;

  setUp(() {
    requests = <http.Request>[];
    final token = buildAuthenticationToken();
    rawToken = token.rawIdToken;
    AuthenticationService.cachedToken = token;
  });

  tearDown(() {
    AuthenticationService.cachedToken = null;
  });

  test('sends a POST with the expected URL, headers, and prompt body', () async {
    await withMockClient<AnalysisResponse>(
      respondWith('ok'),
      () => service.analyzePCBDesign(pcbDesign: _design(), userQuery: 'Is it ok?'),
      requests: requests,
    );

    expect(requests, hasLength(1));
    final http.Request request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.toString(), 'https://copperapp.azurewebsites.net/generatecompletion');
    expect(request.headers['Content-Type'], startsWith('application/json'));
    expect(request.headers['Authorization'], 'Bearer $rawToken');
    final Map<String, dynamic> body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body.keys, <String>['prompt']);
    expect(body['prompt'], contains('The user has provided the following query: Is it ok?'));
  });

  test('returns an AnalysisResponse for a 200 response', () async {
    final AnalysisResponse response = await withMockClient<AnalysisResponse>(
      respondWith('# Looks good'),
      () => service.analyzePCBDesign(pcbDesign: _design(), userQuery: 'Is it ok?'),
    );

    expect(response.prompt, 'Is it ok?');
    expect(response.responseData, '# Looks good');
  });

  test('throws for a non-200 response', () async {
    await expectLater(
      withMockClient<AnalysisResponse>(
        respondWith('boom', 500),
        () => service.analyzePCBDesign(pcbDesign: _design(), userQuery: 'q'),
        requests: requests,
      ),
      throwsA(isA<Exception>().having((Exception e) => e.toString(), 'message', contains('500'))),
    );
    expect(requests, hasLength(1));
  });

  test('throws and sends no request when no token is cached', () async {
    AuthenticationService.cachedToken = null;

    await expectLater(
      withMockClient<AnalysisResponse>(
        respondWith('ok'),
        () => service.analyzePCBDesign(pcbDesign: _design(), userQuery: 'q'),
        requests: requests,
      ),
      throwsA(isA<Exception>().having((Exception e) => e.toString(), 'message', contains('No bearer token'))),
    );
    expect(requests, isEmpty);
  });
}
