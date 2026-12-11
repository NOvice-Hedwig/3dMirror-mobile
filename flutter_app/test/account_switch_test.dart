// Switching accounts without restarting the app: after signing out of one account and
// signing in to another, every screen must see only the new account's data.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/router/app_router.dart';
import 'package:mirror_3d/features/auth/auth_screen.dart';
import 'package:mirror_3d/features/me/me_screen.dart';
import 'package:mirror_3d/main.dart';
import 'package:mirror_3d/providers/locale_provider.dart';
import 'package:mirror_3d/providers/profile_provider.dart';
import 'package:mirror_3d/providers/supplement_provider.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:mirror_3d/services/api/profile_api.dart';
import 'package:mirror_3d/services/api/supplement_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// GET /users/me and GET /supplements/today answer for whichever account's token the
/// request carries, and 401 without a known token (the real backend while signed out).
final _profiles = {
  't1': {'id': 'u1', 'phone': '+8613800138001', 'display_name': 'Tester One',
         'onboarded': true, 'gender': 'female', 'height_cm': 165.0},
  't2': {'id': 'u2', 'phone': '+8613800138002', 'display_name': 'Tester Two',
         'onboarded': true, 'gender': 'male', 'height_cm': 172.0},
};

// Account 01 has two supplements planned today, one logged; account 02 has no plan.
final _today = {
  't1': {'date': '2026-12-10', 'items': [
    {'id': 'a', 'supplement': '肌酸', 'done': false},
    {'id': 'b', 'supplement': 'Glutamine XL', 'done': true},
  ]},
  't2': {'date': '2026-12-10', 'items': []},
};

final _backend = MockClient((r) async {
  final token = (r.headers['Authorization'] ?? '').replaceFirst('Bearer ', '');
  final body = r.url.path == '/supplements/today' ? _today[token] : _profiles[token];
  if (body == null) return http.Response('{"detail":"Not authenticated"}', 401);
  return http.Response.bytes(utf8.encode(json.encode(body)), 200,
      headers: {'content-type': 'application/json'});
});

final _overrides = [
  profileApiProvider.overrideWithValue(ProfileApi(ApiHttp.withInner(_backend))),
  supplementApiProvider.overrideWithValue(SupplementApi(ApiHttp.withInner(_backend))),
];

const _sessionExpiredEn = 'Your session has expired. Please sign in again';

Future<void> _signInAs(String token, String userId) async {
  // What the login screen stores (persistToken + ProfileApi.rememberOnboarded).
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('mirror_token', token);
  await prefs.setString('mirror_user_id', userId);
  await prefs.setString(kOnboardedUserKey, userId);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void _go(WidgetTester tester, Type screen, String location) =>
    GoRouter.of(tester.element(find.byType(screen).first)).go(location);

ProviderContainer _containerOf(WidgetTester tester, Type screen) =>
    ProviderScope.containerOf(tester.element(find.byType(screen)));

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    // flutter_timezone's platform side (ApiHttp's X-Timezone header), faked.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Asia/Shanghai' : null,
    );
  });

  testWidgets('sign out of account 01 and in to 02: Me, the profile used for new '
      'sessions and today\'s supplements are 02\'s', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await _signInAs('t1', 'u1');

    await tester.pumpWidget(AppSession(
      initialLanguage: AppLanguage.en,
      overrides: _overrides,
    ));
    await _settle(tester);
    _go(tester, Scaffold, MirrorRoute.me);
    await _settle(tester);
    expect(find.text('Tester One'), findsOneWidget);
    expect(find.text('Female · 165 cm'), findsOneWidget);
    expect(find.text('1 left to log today'), findsOneWidget);

    final signedIn = _containerOf(tester, MeScreen);

    // Sign out from Me, as on the device.
    await tester.tap(find.text('SIGN  ·  OUT'));
    await _settle(tester);
    expect(find.byType(AuthScreen), findsOneWidget);
    final signedOut = _containerOf(tester, AuthScreen);

    await _signInAs('t2', 'u2');
    _go(tester, AuthScreen, MirrorRoute.me);
    await _settle(tester);

    expect(find.text('Tester One'), findsNothing);
    expect(find.text('Tester Two'), findsOneWidget);
    expect(find.text('Male · 172 cm'), findsOneWidget);
    // 02 has no plan: no count left over from 01.
    expect(find.text('1 left to log today'), findsNothing);
    expect(find.text('Plan what you take, and on which days'), findsOneWidget);
    final today = await _containerOf(tester, MeScreen).read(todaySupplementsProvider.future);
    expect(today.items, isEmpty);
    // The input screen saves a session with this profile's gender and height.
    final profile = await _containerOf(tester, MeScreen).read(profileProvider.future);
    expect((profile.gender, profile.heightCm), ('male', 172.0));
    // Every per-user provider (sessions, logs, challenge, coach, …) is dropped at sign-out,
    // not only the ones a list remembers to reset.
    expect(signedOut, isNot(same(signedIn)),
        reason: 'expected a fresh provider container after sign-out');
  });

  testWidgets('token expires: back to login with the expired notice, and a fresh session',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await _signInAs('t1', 'u1');

    await tester.pumpWidget(AppSession(
      initialLanguage: AppLanguage.en,
      overrides: _overrides,
    ));
    await _settle(tester);
    _go(tester, Scaffold, MirrorRoute.me);
    await _settle(tester);
    final signedIn = _containerOf(tester, MeScreen);

    await SessionEvents.expire('t1');      // what ApiHttp does on a 401 for the stored token
    await _settle(tester);

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text(_sessionExpiredEn), findsOneWidget);
    expect(_containerOf(tester, AuthScreen), isNot(same(signedIn)));
  });
}
