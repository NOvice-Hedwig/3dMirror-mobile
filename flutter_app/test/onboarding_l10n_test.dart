import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/core/theme/app_theme.dart';
import 'package:mirror_3d/core/router/app_router.dart';
import 'package:mirror_3d/features/onboarding/onboarding_screen.dart';
import 'package:mirror_3d/features/onboarding/photo_capture_screen.dart';
import 'package:mirror_3d/providers/profile_provider.dart';
import 'package:mirror_3d/services/api/profile_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Requests the fake backend received.
final requests = <http.Request>[];

/// A backend with an empty profile that echoes saved fields back.
final emptyProfileBackend = MockClient((r) async {
  requests.add(r);
  final saved = r.method == 'PATCH' ? json.decode(r.body) as Map<String, dynamic> : {};
  return http.Response(json.encode({'id': 'u1', 'onboarded': false, ...saved}), 200);
});

Future<void> pumpScreen(WidgetTester tester, Widget screen, String lang) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => screen),
    GoRoute(path: MirrorRoute.photoCapture,
        builder: (_, __) => const Scaffold(body: Text('photo-capture'))),
    GoRoute(path: MirrorRoute.home, builder: (_, __) => const Scaffold(body: Text('home'))),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [profileApiProvider.overrideWithValue(ProfileApi(emptyProfileBackend))],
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
  )));
  await tester.pumpAndSettle();
}

/// Text inside Text.rich spans (titles) is not found by find.text.
Finder richText(String text) => find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText().contains(text));

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    requests.clear();
  });

  testWidgets('onboarding in English: every step translated; the profile is saved to the account',
      (tester) async {
    await pumpScreen(tester, const OnboardingScreen(), 'en');

    expect(find.text('LEGAL & PRIVACY'), findsOneWidget);
    expect(richText('Terms &'), findsOneWidget);
    expect(find.text('Predictions are estimates for reference only, not medical advice'),
        findsOneWidget);
    expect(find.textContaining('third-party AI service provider'), findsOneWidget);
    expect(find.textContaining('encrypted'), findsNothing);
    await tester.tap(find.text('I have read and agree to the Terms of Service'));
    await tester.tap(find.text('I have read and agree to the Privacy Policy'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(richText('basics'), findsOneWidget);
    expect(find.text('Nickname'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(find.text('25 yrs'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('YOUR GOAL'), findsOneWidget);
    await tester.tap(find.text('Build muscle'));
    await tester.pump();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    final patch = requests.singleWhere((r) => r.method == 'PATCH');
    final body = json.decode(patch.body) as Map<String, dynamic>;
    expect(body['goal'], 'build_muscle');
    expect(body['gender'], 'female');
    expect(body['display_name'], '');                 // left empty: the server stores null
    expect(body['birth_year'], DateTime.now().year - 25);
    expect(body['height_cm'], 165);
    expect(body['start_weight_kg'], 60);
    // nothing about the profile or onboarding is kept on the device any more
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
    expect(find.text('photo-capture'), findsOneWidget);
  });

  testWidgets('onboarding in Chinese reads as before', (tester) async {
    await pumpScreen(tester, const OnboardingScreen(), 'zh');
    expect(richText('隐私协议'), findsOneWidget);
    expect(find.text('我已阅读并同意《服务条款》'), findsOneWidget);
    expect(find.text('Terms of Service'), findsOneWidget);   // the English gloss under it
    expect(find.text('下一步'), findsOneWidget);
    await tester.tap(find.text('我已阅读并同意《服务条款》'));
    await tester.tap(find.text('我已阅读并同意《隐私政策》'));
    await tester.pump();
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('昵称'), findsOneWidget);
    expect(find.text('选填'), findsOneWidget);
  });

  testWidgets('each step starts at the top, just below the progress bar (§8.2 #23)',
      (tester) async {
    await pumpScreen(tester, const OnboardingScreen(), 'en');
    double stepGap() {
      final switcher = find.byType(AnimatedSwitcher).first;   // the step switcher
      final step = find.descendant(of: switcher, matching: find.byType(SingleChildScrollView));
      return tester.getTopLeft(step.first).dy - tester.getTopLeft(switcher).dy;
    }
    expect(stepGap(), 0, reason: 'consent');
    await tester.tap(find.text('I have read and agree to the Terms of Service'));
    await tester.tap(find.text('I have read and agree to the Privacy Policy'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(stepGap(), 0, reason: 'basics');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(stepGap(), 0, reason: 'goal');
  });

  testWidgets('photo capture in English and Chinese', (tester) async {
    await pumpScreen(tester, const PhotoCaptureScreen(), 'en');
    expect(find.text('BODY SCAN'), findsOneWidget);
    expect(find.text('0 / 3 done'), findsOneWidget);
    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Stand side-on (90°)'), findsOneWidget);
    expect(find.text('Face away from the camera'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('Skip the rest and finish'), findsOneWidget);

    await pumpScreen(tester, const PhotoCaptureScreen(), 'zh');
    expect(find.text('已完成 0 / 3'), findsOneWidget);
    expect(find.text('前视图'), findsOneWidget);
    expect(find.text('稍后再说'), findsOneWidget);
  });
}
