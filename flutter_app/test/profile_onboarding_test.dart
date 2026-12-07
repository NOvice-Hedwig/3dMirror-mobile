import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/constants/profile_rules.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/core/theme/app_theme.dart';
import 'package:mirror_3d/core/l10n/error_text.dart';
import 'package:mirror_3d/core/router/app_router.dart';
import 'package:mirror_3d/features/onboarding/onboarding_screen.dart';
import 'package:mirror_3d/features/onboarding/photo_capture_screen.dart';
import 'package:mirror_3d/models/user_profile.dart';
import 'package:mirror_3d/providers/profile_provider.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:mirror_3d/services/api/profile_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _onboarding = MirrorRoute.onboarding;
const _photo      = MirrorRoute.photoCapture;
const _auth       = MirrorRoute.auth;
const _home       = MirrorRoute.home;   // '/'

Map<String, dynamic> profileJson({bool onboarded = false, Map<String, dynamic> extra = const {}}) =>
    {'id': 'u1', 'phone': '+8613800138001', 'email': null, 'onboarded': onboarded, ...extra};

/// Requests the fake backend received.
final requests = <http.Request>[];

ProfileApi backend(Future<http.Response> Function(http.Request r) handler) =>
    ProfileApi(MockClient((r) async {
      requests.add(r);
      return handler(r);
    }));

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(json.encode(body)), status,
        headers: {'content-type': 'application/json'});

Future<void> pumpScreen(WidgetTester tester, Widget screen, ProfileApi api,
    {String lang = 'en'}) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(initialLocation: '/screen', routes: [
    GoRoute(path: '/screen', builder: (_, __) => screen),
    GoRoute(path: _photo, builder: (_, __) => const Scaffold(body: Text('photo-capture'))),
    GoRoute(path: _home, builder: (_, __) => const Scaffold(body: Text('home'))),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [profileApiProvider.overrideWithValue(api)],
    child: MaterialApp.router(
      routerConfig: router,
      theme: MirrorTheme.light,
      locale: Locale(lang),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    SharedPreferences.setMockInitialValues({'mirror_token': 't', 'mirror_user_id': 'u1'});
    requests.clear();
  });

  group('routeRedirect: onboarding is per account', () {
    String? go(String path, {String? token = 't', String? user = 'u1', String? onboarded}) =>
        routeRedirect(path: path, token: token, userId: user, onboardedUserId: onboarded);

    test('signed out: only the login screen', () {
      expect(go(_auth, token: null), isNull);
      expect(go(_home, token: null), _auth);
      expect(go(_onboarding, token: null), _auth);
    });

    test('signed in, not onboarded on this device: onboarding and the photo step only', () {
      expect(go(_home), _onboarding);
      expect(go(_auth), _onboarding);
      expect(go(MirrorRoute.me), _onboarding);
      expect(go(_onboarding), isNull);
      expect(go(_photo), isNull);
    });

    test('another account finished onboarding on this device: this one still has to', () {
      expect(go(_home, onboarded: 'someone-else'), _onboarding);
    });

    test('no stored user id counts as not onboarded', () {
      expect(go(_home, user: null, onboarded: 'u1'), _onboarding);
    });

    test('onboarded: everything but login and onboarding', () {
      expect(go(_home, onboarded: 'u1'), isNull);
      expect(go(MirrorRoute.input, onboarded: 'u1'), isNull);
      expect(go(_auth, onboarded: 'u1'), _home);
      expect(go(_onboarding, onboarded: 'u1'), _home);
      expect(go(_photo, onboarded: 'u1'), _home);
    });
  });

  group('UserProfile', () {
    test('reads a full profile', () {
      final p = UserProfile.fromJson(profileJson(onboarded: true, extra: {
        'display_name': 'Ada', 'gender': 'male', 'height_cm': 180, 'birth_year': 1990,
        'goal': 'health', 'start_weight_kg': 75.5,
      }));
      expect([p.displayName, p.gender, p.heightCm, p.birthYear, p.goal, p.startWeightKg, p.onboarded],
          ['Ada', 'male', 180.0, 1990, 'health', 75.5, true]);
    });

    test('reads an empty profile', () {
      final p = UserProfile.fromJson(profileJson());
      expect([p.displayName, p.gender, p.heightCm, p.birthYear, p.goal, p.startWeightKg, p.onboarded],
          [null, null, null, null, null, null, false]);
    });
  });

  test('the age limits are the backend\'s (backend/profile_rules.py)', () {
    expect(kMinAgeYears, 18);
    expect(kMaxAgeYears, 100);
    expect(kDisplayNameMax, 30);
  });

  test('signing out forgets which account onboarded on this device', () async {
    SharedPreferences.setMockInitialValues(
        {'mirror_token': 't', 'mirror_user_id': 'u1', kOnboardedUserKey: 'u1'});
    await SessionEvents.signOut();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kOnboardedUserKey), isNull);
  });

  group('error codes', () {
    test('profile codes have text in both languages', () async {
      for (final (lang, minAge) in [
        ('en', 'You must be at least 18 to use 3D Mirror'),
        ('zh', '需年满 18 岁才能使用'),
      ]) {
        final s = await S.delegate.load(Locale(lang));
        expect(errorCodeText(s, ErrorCode.birthYearOutOfRange), minAge);
        expect(errorCodeText(s, ErrorCode.profileIncomplete), isNotEmpty);
        expect(errorCodeText(s, ErrorCode.termsNotAccepted), isNotEmpty);
      }
    });
  });

  group('onboarding screen', () {
    testWidgets('an account that already onboarded (e.g. on another device) goes home',
        (tester) async {
      final api = backend((r) async => jsonResponse(profileJson(onboarded: true)));
      await pumpScreen(tester, const OnboardingScreen(), api);
      expect(find.text('home'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kOnboardedUserKey), 'u1');
    });

    testWidgets('an interrupted onboarding is filled in from the account', (tester) async {
      final api = backend((r) async => jsonResponse(profileJson(extra: {
        'display_name': 'Ada', 'gender': 'male', 'height_cm': 181,
        'birth_year': DateTime.now().year - 40, 'goal': 'health', 'start_weight_kg': 77.5,
      })));
      await pumpScreen(tester, const OnboardingScreen(), api);
      await tester.tap(find.text('I have read and agree to the Terms of Service'));
      await tester.tap(find.text('I have read and agree to the Privacy Policy'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Ada'), findsOneWidget);
      expect(find.text('40 yrs'), findsOneWidget);
      expect(find.text('181 cm'), findsOneWidget);
      expect(find.text('77.5 kg'), findsOneWidget);
      final male = tester.widget<Text>(find.text('Male'));
      expect(male.style?.fontWeight, FontWeight.w500);   // selected
      // The nickname row is plain like the other rows, not the theme's filled, outlined input.
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration?.filled, isFalse);
      expect(field.decoration?.enabledBorder, InputBorder.none);
      expect(field.decoration?.focusedBorder, InputBorder.none);
    });

    testWidgets('a stored age under the minimum shows the minimum', (tester) async {
      final api = backend((r) async =>
          jsonResponse(profileJson(extra: {'birth_year': DateTime.now().year - 15})));
      await pumpScreen(tester, const OnboardingScreen(), api);
      await tester.tap(find.text('I have read and agree to the Terms of Service'));
      await tester.tap(find.text('I have read and agree to the Privacy Policy'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('18 yrs'), findsOneWidget);
    });

    testWidgets('the nickname is sent, and a rejected save shows the reason and stays',
        (tester) async {
      final api = backend((r) async => r.method == 'PATCH'
          ? jsonResponse({'code': 'birth_year_out_of_range', 'detail': '…'}, 422)
          : jsonResponse(profileJson()));
      await pumpScreen(tester, const OnboardingScreen(), api);
      await tester.tap(find.text('I have read and agree to the Terms of Service'));
      await tester.tap(find.text('I have read and agree to the Privacy Policy'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  Ada  ');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wellness'));
      await tester.pump();
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      final patch = requests.singleWhere((r) => r.method == 'PATCH');
      expect((json.decode(patch.body) as Map)['display_name'], '  Ada  ');   // trimmed by the server
      expect(find.text('You must be at least 18 to use 3D Mirror'), findsOneWidget);
      expect(find.text('photo-capture'), findsNothing);
      expect(find.text('Get started'), findsOneWidget);   // can try again
    });
  });

  group('photo step finishes onboarding', () {
    testWidgets('Later records it on the account and on this device', (tester) async {
      final api = backend((r) async => jsonResponse(profileJson(onboarded: true)));
      await pumpScreen(tester, const PhotoCaptureScreen(), api);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      final post = requests.singleWhere((r) => r.method == 'POST');
      expect(post.url.path, '/users/me/onboarding');
      expect(json.decode(post.body), {'terms_accepted': true});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kOnboardedUserKey), 'u1');
    });

    testWidgets('a failure keeps the user on the photo step with the reason', (tester) async {
      final api = backend((r) async =>
          jsonResponse({'code': 'profile_incomplete', 'detail': '…'}, 400));
      await pumpScreen(tester, const PhotoCaptureScreen(), api, lang: 'zh');
      await tester.tap(find.text('稍后再说'));
      await tester.pumpAndSettle();
      expect(find.text('请先完善个人资料'), findsOneWidget);
      expect(find.text('稍后再说'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kOnboardedUserKey), isNull);
    });
  });
}
