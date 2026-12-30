import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Signature for a function that answers a mocked HTTP request.
typedef MockHandler = FutureOr<http.Response> Function(http.Request request);

/// Runs [body] inside a zone where the `package:http` top-level functions use a [MockClient].
///
/// Every request is appended to [requests] (if provided) before [handler] answers it.
Future<T> withMockClient<T>(
  MockHandler handler,
  FutureOr<T> Function() body, {
  List<http.Request>? requests,
}) {
  return http.runWithClient<Future<T>>(
    () async => body(),
    () => MockClient((http.Request request) async {
      requests?.add(request);
      return handler(request);
    }),
  );
}

/// Returns a handler that always answers with [body] and [statusCode].
MockHandler respondWith(String body, [int statusCode = 200]) =>
    (http.Request request) => http.Response(
          body,
          statusCode,
          headers: <String, String>{'content-type': 'application/json'},
        );
