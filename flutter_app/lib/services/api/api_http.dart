import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'local_time.dart';
import 'session_store.dart';

/// Thrown instead of a generic API error when the server rejects the stored token (401).
///
/// By the time a caller sees it, the session has already been cleared and the app root
/// is navigating to the login screen, so screens can treat it like any other error.
/// The user-facing message is the root's translated `sessionExpired` snackbar; this text is
/// technical, like other exceptions' toString.
class UnauthorizedException implements Exception {
  const UnauthorizedException();
  @override
  String toString() => 'UnauthorizedException: session expired (401)';
}

enum SessionEndReason { expired, signedOut }

/// Device setting holding the user id of the account that finished onboarding on this
/// device (written by ProfileApi.rememberOnboarded). The router compares it with the
/// signed-in user id, so another account on the same device goes through onboarding.
const kOnboardedUserKey = 'mirror_onboarded_user';

/// The single place a session ends. Clears the stored token and user id, then notifies
/// the app root (main.dart), which resets per-user providers and navigates to /auth.
class SessionEvents {
  SessionEvents._();

  static final _controller = StreamController<SessionEndReason>.broadcast();
  static Stream<SessionEndReason> get stream => _controller.stream;

  /// Ends the session only if [usedToken] is still the stored token: a late 401 for an
  /// old token (after re-login), or a second parallel 401, must not end the new session.
  /// Calls run one at a time, so parallel 401s see the token the first one cleared.
  static Future<void> expire(String usedToken) =>
      _expiring = _expiring.then((_) async {
        if (await SessionStore.token() != usedToken) return;
        await _clear();
        _controller.add(SessionEndReason.expired);
      });
  static Future<void> _expiring = Future.value();

  static Future<void> signOut() async {
    await _clear();
    _controller.add(SessionEndReason.signedOut);
  }

  static Future<void> _clear() async {
    await SessionStore.clear();
    await (await SharedPreferences.getInstance()).remove(kOnboardedUserKey);
  }
}

/// Shared HTTP client for every backend call.
///
/// - Adds the X-Timezone header (see local_time.dart).
/// - On 401 for a request that carried the stored token, ends the session and throws
///   [UnauthorizedException], so no screen has to handle expired tokens itself.
class ApiHttp extends http.BaseClient {
  ApiHttp._(this._inner);
  static final ApiHttp instance = ApiHttp._(http.Client());

  /// Wraps a fake inner client (e.g. package:http/testing.dart MockClient) in tests.
  @visibleForTesting
  factory ApiHttp.withInner(http.Client inner) => ApiHttp._(inner);

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.headers.addAll(await timezoneHeader());
    final response = await _inner.send(request);
    if (response.statusCode != 401) return response;

    await response.stream.drain<void>();
    final usedToken = _bearerToken(request.headers['Authorization']);
    if (usedToken != null) {
      await SessionEvents.expire(usedToken);
    }
    throw const UnauthorizedException();
  }

  static String? _bearerToken(String? header) {
    if (header == null || !header.startsWith('Bearer ')) return null;
    final token = header.substring('Bearer '.length).trim();
    return token.isEmpty ? null : token;
  }
}
