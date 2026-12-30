
import 'package:copper_app/services/authentication/models/id_token.dart';

/// Represents an access token obtained from authentication against the SSO system.
class AuthenticationToken {
  /// The requested access token. The app can use this token to authenticate to the secured resource, such as a web API.
  final String token;

  /// Indicates the token type value. The only type that Microsoft Entra ID supports is `Bearer`.
  final String tokenType;

  /// How long the access token is valid, in seconds.
  final int? expiresIn;

  /// A timestamp for when the token expires. This information is not directly included in the token itself. Instead, it
  /// is calculated based on the current time and the [expiresIn] value based on when the token was received.
  final DateTime expiresAt;

  /// The scopes for which the [token] provides valid access. Separate scopes are separated by spaces.
  final String scopes;

  /// An OAuth 2.0 refresh token. The app can use this token to acquire other access tokens after the current access
  /// token expires. Refresh tokens are long-lived. They can maintain access to resources for extended periods.
  final String refreshToken;

  /// A JSON Web Token (JWT). The app can decode the segments of this token to request information about the user who
  /// signed in.
  final IdToken idToken;

  /// The raw ID token string.
  final String rawIdToken;

  /// Initializes a new instance of the [AuthenticationToken] class.
  AuthenticationToken({
    required this.token,
    required this.tokenType,
    required this.expiresIn,
    required this.expiresAt,
    required this.scopes,
    required this.refreshToken,
    required this.idToken,
    required this.rawIdToken,
  });

  /// Creates a new instance of the [AuthenticationToken] class from a JSON object.
  factory AuthenticationToken.fromJson(Map<String, dynamic> json) {
    final int? expiresIn = json['expires_in'] as int?;
    // A serialized token (see [toJson]) carries an absolute "expires_at" timestamp, which is preferred because
    // "expires_in" is meaningless once time has passed. Otherwise the expiry is calculated from "expires_in"; if that
    // is also absent, the token is assumed to be expired already.
    final String? expiresAtString = json['expires_at'] as String?;
    final DateTime expiresAt = expiresAtString != null
        ? DateTime.parse(expiresAtString)
        : DateTime.now().add(Duration(seconds: expiresIn ?? 0));

    // Get an IdToken from the "id_token" field.
    // The raw ID token is the JWT string when "id_token" is a String. When "id_token" is a Map of already-decoded
    // claims, no JWT string is available, so [rawIdToken] is the empty string.
    IdToken idToken;
    String rawIdToken;
    if (json['id_token'] is String) {
      rawIdToken = json['id_token'] as String;
      idToken = IdToken.fromJwt(rawIdToken);
    } else if (json['id_token'] is Map<String, dynamic>) {
      rawIdToken = '';
      idToken = IdToken.fromJson(json['id_token'] as Map<String, dynamic>);
    } else {
      throw Exception('Failed to parse id_token');
    }

    return AuthenticationToken(
      token: json['access_token'] as String,
      tokenType: json['token_type'] as String,
      expiresIn: expiresIn,
      expiresAt: expiresAt,
      scopes: json['scope'] as String,
      refreshToken: json['refresh_token'] as String,
      idToken: idToken,
      rawIdToken: rawIdToken,
    );
  }

  /// Converts the [AuthenticationToken] instance to a JSON object.
  ///
  /// The "id_token" property holds the [rawIdToken] string. Both "expires_in" (when known) and the absolute
  /// "expires_at" timestamp are written; [AuthenticationToken.fromJson] prefers "expires_at", so a token restored
  /// at an arbitrary later time keeps its original expiry.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'access_token': token,
      'token_type': tokenType,
      if (expiresIn != null) 'expires_in': expiresIn,
      'expires_at': expiresAt.toIso8601String(),
      'scope': scopes,
      'refresh_token': refreshToken,
      'id_token': rawIdToken,
    };
  }

  /// Returns a representation of the token as a serialized JSON string.
  @override
  String toString() {
    return toJson().toString();
  }
}
