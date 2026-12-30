import 'dart:convert';

import 'package:copper_app/services/authentication/models/authentication_token.dart';
import 'package:copper_app/services/authentication/models/user.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

/// Builds a JWT string whose payload matches what `IdToken.fromJwt` reads.
String buildIdTokenJwt({
  String aud = 'test-client-id',
  String iss = 'https://login.example.com/test-tenant/v2.0',
  int iat = 1700000000,
  int nbf = 1700000000,
  int exp = 1900000000,
  String email = 'jane@example.com',
  String name = 'Jane Tester',
  String sub = 'subject-123',
}) {
  return JWT(<String, dynamic>{
    'aud': aud,
    'iss': iss,
    'iat': iat,
    'nbf': nbf,
    'exp': exp,
    'email': email,
    'name': name,
    'sub': sub,
  }).sign(SecretKey('test-secret'));
}

/// Builds a token endpoint response JSON map. Omit `expires_in` by passing [expiresIn] as `null`.
Map<String, dynamic> buildTokenResponseJson({
  String? idToken,
  String accessToken = 'access-token',
  String refreshToken = 'refresh-token',
  int? expiresIn = 3600,
  String scope = 'openid profile',
}) {
  return <String, dynamic>{
    'access_token': accessToken,
    'token_type': 'Bearer',
    if (expiresIn != null) 'expires_in': expiresIn,
    'scope': scope,
    'refresh_token': refreshToken,
    'id_token': idToken ?? buildIdTokenJwt(),
  };
}

/// Builds a token endpoint response body as a JSON string.
String buildTokenResponseBody({
  String? idToken,
  String accessToken = 'access-token',
  String refreshToken = 'refresh-token',
  int? expiresIn = 3600,
}) {
  return jsonEncode(
    buildTokenResponseJson(
      idToken: idToken,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: expiresIn,
    ),
  );
}

/// Builds an [AuthenticationToken] through `AuthenticationToken.fromJson`.
AuthenticationToken buildAuthenticationToken({
  String? idToken,
  String accessToken = 'access-token',
  String refreshToken = 'refresh-token',
  int? expiresIn = 3600,
}) {
  return AuthenticationToken.fromJson(
    buildTokenResponseJson(
      idToken: idToken,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: expiresIn,
    ),
  );
}

/// Builds a [User] from a freshly built [AuthenticationToken].
User buildUser({String email = 'jane@example.com', String name = 'Jane Tester'}) {
  return User.fromToken(buildAuthenticationToken(idToken: buildIdTokenJwt(email: email, name: name)));
}
