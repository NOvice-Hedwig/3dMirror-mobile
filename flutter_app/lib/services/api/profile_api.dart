import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/error_text.dart';
import '../../models/user_profile.dart';
import 'api_http.dart';
import 'auth_api.dart';

/// A rejected profile request. Show it with `serverErrorText(S.of(context), e)`.
class ProfileException implements Exception, ServerError {
  @override final int status;
  @override final String? code;
  @override final String? detail;
  const ProfileException(this.status, {this.code, this.detail});

  factory ProfileException.fromResponse(http.Response r) {
    String? code, detail;
    try {
      final b = json.decode(utf8.decode(r.bodyBytes));
      if (b is Map) {
        if (b['code'] is String) code = b['code'] as String;
        if (b['detail'] is String) detail = b['detail'] as String;
      }
    } on FormatException {
      // not JSON
    }
    return ProfileException(r.statusCode, code: code, detail: detail);
  }

  @override String toString() => 'ProfileException($status, $code, $detail)';
}

/// GET/PATCH /users/me and POST /users/me/onboarding.
class ProfileApi {
  ProfileApi(this._http);
  final http.Client _http;

  static const _base = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000');

  Future<Map<String, String>> _headers() async => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${await AuthApi.instance.getToken() ?? ''}',
  };

  Future<UserProfile> fetchMe() async =>
      _profile(await _http.get(Uri.parse('$_base/users/me'), headers: await _headers()));

  /// Saves the given fields only. A null `display_name` clears the nickname.
  Future<UserProfile> update(Map<String, Object?> fields) async =>
      _profile(await _http.patch(Uri.parse('$_base/users/me'),
          headers: await _headers(), body: json.encode(fields)));

  /// Records that this account finished onboarding (and accepted the terms).
  Future<UserProfile> completeOnboarding() async =>
      _profile(await _http.post(Uri.parse('$_base/users/me/onboarding'),
          headers: await _headers(), body: json.encode({'terms_accepted': true})));

  /// Remembers on this device that [profile]'s account has finished onboarding.
  static Future<void> rememberOnboarded(UserProfile profile) async {
    if (!profile.onboarded) return;
    await (await SharedPreferences.getInstance()).setString(kOnboardedUserKey, profile.id);
  }

  UserProfile _profile(http.Response r) {
    if (r.statusCode != 200) throw ProfileException.fromResponse(r);
    return UserProfile.fromJson(json.decode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>);
  }
}
