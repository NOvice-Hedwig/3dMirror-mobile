import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/l10n/error_text.dart';
import '../../models/supplement_plan.dart';
import 'auth_api.dart';

/// A rejected supplement plan request. Show it with `serverErrorText(S.of(context), e)`.
class SupplementException implements Exception, ServerError {
  @override final int status;
  @override final String? code;
  @override final String? detail;
  const SupplementException(this.status, {this.code, this.detail});

  factory SupplementException.fromResponse(http.Response r) {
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
    return SupplementException(r.statusCode, code: code, detail: detail);
  }

  @override String toString() => 'SupplementException($status, $code, $detail)';
}

/// /supplements/plan (the user's plan) and /supplements/today (today's checklist).
class SupplementApi {
  SupplementApi(this._http);
  final http.Client _http;

  static const _base = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000');

  Future<Map<String, String>> _headers() async => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${await AuthApi.instance.getToken() ?? ''}',
  };

  Uri _uri(String path) => Uri.parse('$_base/supplements$path');

  Future<List<SupplementPlanItem>> fetchPlan() async {
    final r = await _http.get(_uri('/plan'), headers: await _headers());
    return [
      for (final j in _json(r, 200) as List)
        SupplementPlanItem.fromJson(j as Map<String, dynamic>),
    ];
  }

  Future<SupplementPlanItem> add(String supplement, List<int> daysOfWeek) async {
    final r = await _http.post(_uri('/plan'), headers: await _headers(),
        body: json.encode({'supplement': supplement, 'days_of_week': daysOfWeek}));
    return SupplementPlanItem.fromJson(_json(r, 201) as Map<String, dynamic>);
  }

  Future<SupplementPlanItem> update(String id, String supplement, List<int> daysOfWeek) async {
    final r = await _http.patch(_uri('/plan/$id'), headers: await _headers(),
        body: json.encode({'supplement': supplement, 'days_of_week': daysOfWeek}));
    return SupplementPlanItem.fromJson(_json(r, 200) as Map<String, dynamic>);
  }

  Future<void> delete(String id) async {
    final r = await _http.delete(_uri('/plan/$id'), headers: await _headers());
    if (r.statusCode != 204) throw SupplementException.fromResponse(r);
  }

  /// Today's planned items (the user's local day, from X-Timezone) and whether each is logged.
  Future<TodaySupplements> fetchToday() async {
    final r = await _http.get(_uri('/today'), headers: await _headers());
    return TodaySupplements.fromJson(_json(r, 200) as Map<String, dynamic>);
  }

  Object? _json(http.Response r, int expected) {
    if (r.statusCode != expected) throw SupplementException.fromResponse(r);
    return json.decode(utf8.decode(r.bodyBytes));
  }
}
