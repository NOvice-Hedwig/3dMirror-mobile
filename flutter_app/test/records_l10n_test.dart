// Batch 4 (records): input, history, snapshot, compare and predict screens, and the
// predict "not enough data" error code.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/core/l10n/error_text.dart';
import 'package:mirror_3d/core/l10n/session_labels.dart';
import 'package:mirror_3d/core/router/app_router.dart';
import 'package:mirror_3d/core/theme/design_tokens.dart';
import 'package:mirror_3d/core/widgets/body_viewport.dart';
import 'package:mirror_3d/features/compare/compare_screen.dart';
import 'package:mirror_3d/features/history/history_screen.dart';
import 'package:mirror_3d/features/input/input_screen.dart';
import 'package:mirror_3d/features/predict/predict_screen.dart';
import 'package:mirror_3d/features/snapshot/snapshot_screen.dart';
import 'package:mirror_3d/models/models.dart';
import 'package:mirror_3d/models/predict_models.dart';
import 'package:mirror_3d/providers/home_provider.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:mirror_3d/services/api/predict_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _cjk = RegExp(r'[㐀-鿿]');

const _metrics = {
  'weeks': 4, 'predicted_weight_kg': 59.0, 'weight_delta_kg': -1.0,
  'predicted_body_fat_pct': 21.0, 'body_fat_delta_pct': -1.0, 'predicted_waist_cm': 70.0,
  'waist_delta_cm': -1.0, 'confidence': 0.6, 'data_points': 2, 'trend_capped': false,
};

// Not enough body-fat or waist data for a trend, and the weight trend was capped.
const _partialCapped = {
  'weeks': 4, 'predicted_weight_kg': 57.0, 'weight_delta_kg': -3.0,
  'predicted_body_fat_pct': null, 'body_fat_delta_pct': null, 'predicted_waist_cm': null,
  'waist_delta_cm': null, 'confidence': 0.07, 'data_points': 2, 'trend_capped': true,
};

const _notEnough = {
  'detail': '数据不足，请在相隔至少 7 天的两天记录身体数据', 'code': 'predict_not_enough_data'};

Map<String, dynamic> _session(String id, String createdAt, double kg, String? workout) => {
  'id': id, 'user_id': 'u1', 'created_at': createdAt,
  'body_data': {'weight_kg': kg, 'body_fat_pct': 22.0},
  'avatar_params': {
    'height_norm': .5, 'weight_norm': .5, 'body_fat_norm': .5, 'waist_norm': .5,
    'hip_norm': .5, 'shoulder_norm': .5, 'muscle_norm': .5, 'gender': 'female',
  },
  'activity_data': workout == null ? null : {'workout_type': workout, 'duration_min': 40},
};

// One fake backend for the whole file; each test sets the responses it needs.
http.Response Function(http.Request) respond = (_) => http.Response('{}', 200);
final fakeClient = MockClient((req) async => respond(req));

/// Global y of the alphabetic baseline of the single Text matched by [f].
double baselineY(WidgetTester tester, Finder f) {
  final box = tester.renderObject<RenderBox>(f);
  final top = box.getDryBaseline(box.constraints, TextBaseline.alphabetic)!;
  return box.localToGlobal(Offset(0, top)).dy;
}

/// Space below the baseline of the Text matched by [f], minus the font's own descent at the
/// same size. Negative means descenders (the tail of "3", "5", "7", "9" in Cormorant) reach
/// past the box into whatever is below (§8.2 #20). The box height is whole pixels, so allow
/// about half a pixel.
double spaceBelowBaselineMinusDescent(WidgetTester tester, Finder f, TextStyle style) {
  final box = tester.renderObject<RenderBox>(f);
  final below = box.size.height - box.getDryBaseline(box.constraints, TextBaseline.alphabetic)!;
  final natural = TextPainter(
    text: TextSpan(text: '0', style: TextStyle(
        fontFamily: style.fontFamily, fontFamilyFallback: style.fontFamilyFallback,
        fontSize: style.fontSize)),
    textDirection: TextDirection.ltr,
  )..layout();
  return below - (natural.height - natural.computeDistanceToActualBaseline(TextBaseline.alphabetic));
}

Finder richText(String text) => find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText() == text);

/// Runs [body] ignoring RenderFlex overflows only. The test font draws every glyph 1 em wide,
/// far wider than the app's display fonts, so the big numbers on Predict and Compare overflow
/// here but not on a device; their layout is checked on the emulator instead.
Future<void> ignoringTestFontOverflow(Future<void> Function() body) async {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    if (!d.exceptionAsString().contains('A RenderFlex overflowed')) original?.call(d);
  };
  try {
    await body();
  } finally {
    FlutterError.onError = original;
  }
}

http.Response jsonResponse(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(json.encode(body)), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  final zh = lookupS(const Locale('zh'));
  final en = lookupS(const Locale('en'));

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    http.runWithClient(() => ApiHttp.instance, () => fakeClient);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'mirror_token': 'tok'});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Europe/London' : null,
    );
  });

  group('labels', () {
    test('workout types read as before in Chinese and have English labels', () {
      const before = {
        WorkoutType.strength: '力量', WorkoutType.cardio: '有氧', WorkoutType.hiit: 'HIIT',
        WorkoutType.walk: '步行', WorkoutType.yoga: '瑜伽', WorkoutType.swim: '游泳',
        WorkoutType.cycling: '骑行', WorkoutType.rest: '休息日', WorkoutType.other: '其他',
      };
      for (final t in WorkoutType.values) {
        expect(workoutKindLabel(zh, t), before[t], reason: t.name);
        expect(_cjk.hasMatch(workoutKindLabel(en, t)), isFalse, reason: t.name);
      }
      expect(workoutKindLabel(en, WorkoutType.rest), 'Rest day');
    });

    test('intensity labels: Chinese as before, English short enough for the 36px chips', () {
      expect(Intensity.values.map((i) => intensityLabel(zh, i)), ['轻', '中', '强']);
      for (final i in Intensity.values) {
        expect(intensityLabel(en, i).length, lessThanOrEqualTo(4), reason: i.name);
      }
    });

    test('the predict error code has a translation', () {
      expect(errorCodeText(en, ErrorCode.predictNotEnoughData), 'Not enough data');
      expect(errorCodeText(zh, ErrorCode.predictNotEnoughData), '数据不足');
    });
  });

  group('PredictedMetrics', () {
    test('body fat and waist may be null; trend_capped is read', () {
      final m = PredictedMetrics.fromJson(_partialCapped);
      expect(m.predictedWeightKg, 57.0);
      expect(m.predictedBodyFatPct, isNull);
      expect(m.bodyFatDeltaPct, isNull);
      expect(m.predictedWaistCm, isNull);
      expect(m.waistDeltaCm, isNull);
      expect(m.trendCapped, isTrue);
      final full = PredictedMetrics.fromJson(_metrics);
      expect((full.predictedBodyFatPct, full.waistDeltaCm, full.trendCapped), (21.0, -1.0, false));
    });
  });

  group('PredictApi', () {
    test('400 with predict_not_enough_data becomes InsufficientDataException', () async {
      respond = (_) => jsonResponse(_notEnough, 400);
      await expectLater(PredictApi.instance.fetchPredict(4),
          throwsA(isA<InsufficientDataException>()));
    });

    test('another 400 is not mistaken for "not enough data"', () async {
      respond = (_) => jsonResponse({'detail': 'weeks must be positive'}, 400);
      await expectLater(PredictApi.instance.fetchPredict(4),
          throwsA(isNot(isA<InsufficientDataException>())));
    });
  });

  Future<void> pumpScreen(WidgetTester tester, Widget screen, String lang,
      {List<Override> overrides = const []}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());   // fresh state: screens load in initState
    await tester.pumpWidget(ProviderScope(overrides: overrides, child: MaterialApp(
      locale: Locale(lang),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: screen,
    )));
    await tester.pumpAndSettle();
  }

  group('screens', () {
    testWidgets('predict without enough data, in English and Chinese', (tester) async {
      respond = (req) => req.url.path == '/predict'
          ? jsonResponse(_notEnough, 400)
          : jsonResponse([]);
      await pumpScreen(tester, const PredictScreen(), 'en');
      expect(find.text('Not enough data'), findsOneWidget);
      expect(find.text('Log your body data on 2 days at least\na week apart to unlock predictions'),
          findsOneWidget);
      expect(find.text('4 W'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      await pumpScreen(tester, const PredictScreen(), 'zh');
      expect(find.text('数据不足'), findsOneWidget);
      expect(find.text('在相隔至少 7 天的两天记录身体数据后\n预测功能将自动开启'), findsOneWidget);
      expect(find.text('返回'), findsOneWidget);
    });

    testWidgets('predict with missing body fat and waist and a capped trend, in both languages',
        (tester) async {
      respond = (req) => req.url.path == '/predict'
          ? jsonResponse(_partialCapped)
          : jsonResponse([]);
      await ignoringTestFontOverflow(() async {
        await pumpScreen(tester, const PredictScreen(), 'en');
        expect(find.text('57.0'), findsOneWidget);
        expect(find.text('—'), findsNWidgets(2));          // body fat and waist
        expect(find.text('%'), findsNothing);
        expect(find.text('cm'), findsNothing);
        expect(find.text('Limited to a realistic pace'), findsOneWidget);
        expect(find.text('7%'), findsOneWidget);            // confidence

        await pumpScreen(tester, const PredictScreen(), 'zh');
        expect(find.text('—'), findsNWidgets(2));
        expect(find.text('已按合理变化速度限制'), findsOneWidget);
      });
    });

    testWidgets('predict with every metric and no cap shows no caption', (tester) async {
      respond = (req) => req.url.path == '/predict' ? jsonResponse(_metrics) : jsonResponse([]);
      await ignoringTestFontOverflow(() async {
        await pumpScreen(tester, const PredictScreen(), 'en');
        expect(find.text('59.0'), findsOneWidget);
        expect(find.text('21.0'), findsOneWidget);
        expect(find.text('70.0'), findsOneWidget);
        expect(find.text('—'), findsNothing);
        expect(find.text('Limited to a realistic pace'), findsNothing);
      });
    });

    testWidgets('predict: the big numbers keep room for descenders; units share their baseline '
        '(§8.2 #20)', (tester) async {
      respond = (req) => req.url.path == '/predict' ? jsonResponse(_metrics) : jsonResponse([]);
      for (final lang in ['en', 'zh']) {
        await pumpScreen(tester, const PredictScreen(), lang);
        for (final (number, unit, style) in [
          ('59.0', 'kg', MirrorText.displayHero),
          ('21.0', '%', MirrorText.displayXl),
        ]) {
          expect(spaceBelowBaselineMinusDescent(tester, find.text(number), style),
              greaterThanOrEqualTo(-0.5), reason: '$lang $number');
          expect(baselineY(tester, find.text(unit).first),
              closeTo(baselineY(tester, find.text(number)), 0.01), reason: '$lang $unit');
        }
        expect(tester.takeException(), isNull, reason: lang);
      }
    });

    testWidgets('history in English: empty state, then a list', (tester) async {
      respond = (_) => jsonResponse([]);
      await pumpScreen(tester, const HistoryScreen(), 'en');
      expect(find.text('No sessions yet'), findsOneWidget);
      expect(find.text('Start logging'), findsOneWidget);

      final sessions = [
        _session('b', '2026-11-10T09:00:00Z', 60.0, 'strength'),
        _session('a', '2026-11-03T09:00:00Z', 61.2, null),
      ];
      // Selecting shows a predict row per range, with the predicted weight.
      respond = (req) => req.url.path == '/predict' ? jsonResponse(_metrics) : jsonResponse(sessions);
      await pumpScreen(tester, const HistoryScreen(), 'en');
      expect(find.text('RECORDS'), findsOneWidget);
      expect(find.text('Strength  ·  40 min'), findsOneWidget);
      expect(find.text('vs prev'), findsOneWidget);
      await tester.tap(find.text('COMPARE  ·  SELECT'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Compare'), findsOneWidget);
      expect(find.text('PREDICT'), findsNWidgets(3));
      expect(find.text('59.0'), findsNWidgets(3));
      expect(tester.takeException(), isNull);   // no overflow, e.g. the PREDICT tag

      await pumpScreen(tester, const HistoryScreen(), 'zh');
      expect(find.text('力量  ·  40 min'), findsOneWidget);
    });

    testWidgets("predict's HISTORY · COMPARE opens history in compare mode with the oldest and "
        'newest sessions selected (§8.2 #21)', (tester) async {
      final sessions = [
        _session('c', '2026-11-17T09:00:00Z', 59.4, null),
        _session('b', '2026-11-10T09:00:00Z', 60.0, 'strength'),
        _session('a', '2026-11-03T09:00:00Z', 61.2, null),
      ];
      respond = (req) => req.url.path == '/predict' ? jsonResponse(_metrics) : jsonResponse(sessions);
      final pushed = <Uri>[];
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (c, s) => const PredictScreen()),
        GoRoute(path: MirrorRoute.history, builder: (c, s) {
          pushed.add(s.uri);
          return HistoryScreen(startInCompare: s.uri.queryParameters['compare'] == '1');
        }),
        GoRoute(path: MirrorRoute.compare, builder: (c, s) {
          pushed.add(s.uri);
          return const SizedBox();
        }),
      ]);
      addTearDown(router.dispose);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await ignoringTestFontOverflow(() async {
        await tester.pumpWidget(ProviderScope(child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        )));
        await tester.pumpAndSettle();
        final button = find.text('HISTORY  ·  COMPARE');
        await tester.scrollUntilVisible(button, 200);
        await tester.tap(button);
        await tester.pumpAndSettle();
      });
      expect(pushed.single.toString(), '${MirrorRoute.history}?compare=1');
      expect(find.text('2 selected'), findsOneWidget);
      await tester.tap(find.text('Compare'));
      await tester.pumpAndSettle();
      final compare = pushed.where((u) => u.path == MirrorRoute.compare).single;
      expect(compare.queryParameters, {'a': 'a', 'b': 'c'});   // oldest, newest
    });

    testWidgets('history opened normally is not in compare mode', (tester) async {
      respond = (req) => req.url.path == '/predict'
          ? jsonResponse(_metrics)
          : jsonResponse([_session('b', '2026-11-10T09:00:00Z', 60.0, null),
                          _session('a', '2026-11-03T09:00:00Z', 61.2, null)]);
      await pumpScreen(tester, const HistoryScreen(), 'en');
      expect(find.text('COMPARE  ·  SELECT'), findsOneWidget);
      expect(find.text('2 selected'), findsNothing);
    });

    testWidgets('history in compare mode with no sessions shows the empty state', (tester) async {
      respond = (_) => jsonResponse([]);
      await pumpScreen(tester, const HistoryScreen(startInCompare: true), 'zh');
      expect(find.text(zh.historyEmpty), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('history compare mode without a prediction (one session)', (tester) async {
      // Was ONBOARDING §8.2 #16: the predict rows threw in build when predict failed.
      respond = (req) => req.url.path == '/predict'
          ? jsonResponse(_notEnough, 400)
          : jsonResponse([_session('a', '2026-11-03T09:00:00Z', 61.2, null)]);
      await pumpScreen(tester, const HistoryScreen(), 'en');
      await tester.tap(find.text('COMPARE  ·  SELECT'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('PREDICT'), findsNWidgets(3));
      expect(find.text('—'), findsNWidgets(3));        // no predicted weight
      expect(find.text('Select 2 more'), findsOneWidget);
    });

    testWidgets('snapshots in English; the summary values share one baseline', (tester) async {
      respond = (_) => jsonResponse([
        _session('b', '2026-11-10T09:00:00Z', 60.0, 'yoga'),
        _session('a', '2026-11-03T09:00:00Z', 61.2, null),
      ]);
      await pumpScreen(tester, const SnapshotScreen(), 'en');
      // "WEIGHT CHANGE" / "DAYS ACTIVE" may wrap; the values must still line up.
      final values = [find.text('2'), find.text('-1.2 kg'), find.text('7')];
      expect(values.map((f) => baselineY(tester, f)).toSet(), hasLength(1));
      expect(find.text('2 RECORDS'), findsOneWidget);
      expect(find.text('SESSIONS'), findsOneWidget);
      expect(find.text('WEIGHT CHANGE'), findsOneWidget);
      expect(find.text('DAYS ACTIVE'), findsOneWidget);
      expect(find.text('Yoga'), findsOneWidget);
      expect(find.text('LATEST'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await pumpScreen(tester, const SnapshotScreen(), 'zh');
      expect(values.map((f) => baselineY(tester, f)).toSet(), hasLength(1));
      expect(find.text('次'), findsOneWidget);
    });

    // The predict-to-avatar mappings (not avatar-owned; ONBOARDING §6 "Photo analysis data
    // contract"): weight delta / 60 and waist delta / 30, each within ±0.3. No waist trend
    // means no waist change.
    final template = SessionRecord.fromJson(_session('a', '2026-11-03T09:00:00Z', 61.2, null));

    Map<String, dynamic> predictWith({required double weightDelta, double? waistDelta}) => {
      ..._partialCapped,
      'weight_delta_kg': weightDelta,
      'predicted_waist_cm': waistDelta == null ? null : 70.0 + waistDelta,
      'waist_delta_cm': waistDelta,
    };

    for (final (waistDelta, waistNorm) in [(null, .5), (-1.5, .45)]) {
      testWidgets('predict screen avatar: weight moves, waist delta $waistDelta', (tester) async {
        respond = (req) => req.url.path == '/predict'
            ? jsonResponse(predictWith(weightDelta: -3.0, waistDelta: waistDelta))
            : jsonResponse([]);
        await ignoringTestFontOverflow(() => pumpScreen(tester, const PredictScreen(), 'en',
            overrides: [latestSessionProvider.overrideWithValue(template)]));
        final p = tester.widget<BodyViewport>(find.byType(BodyViewport)).avatarParams!;
        expect(p.weightNorm, closeTo(.45, 1e-9));     // .5 + (-3.0 / 60)
        expect(p.waistNorm, closeTo(waistNorm, 1e-9));
        expect(p.hipNorm, .5);
      });

      testWidgets('compare screen avatar: weight moves, waist delta $waistDelta', (tester) async {
        respond = (req) => req.url.path == '/predict'
            ? jsonResponse(predictWith(weightDelta: -3.0, waistDelta: waistDelta))
            : jsonResponse(_session('a', '2026-11-03T09:00:00Z', 61.2, null));
        await ignoringTestFontOverflow(() =>
            pumpScreen(tester, const CompareScreen(idA: 'a', idB: kPredictId4), 'en'));
        final viewports = tester.widgetList<BodyViewport>(find.byType(BodyViewport)).toList();
        expect(viewports, hasLength(2));
        expect(viewports[0].avatarParams!.weightNorm, .5);      // session A as is
        final b = viewports[1].avatarParams!;                     // 4-week prediction
        expect(b.weightNorm, closeTo(.45, 1e-9));
        expect(b.waistNorm, closeTo(waistNorm, 1e-9));
      });
    }

    testWidgets('input in English and Chinese', (tester) async {
      await pumpScreen(tester, const InputScreen(), 'en');
      expect(find.text('BODY  ·  DATA'), findsOneWidget);
      expect(richText('Tell me\nabout your body'), findsOneWidget);   // space before the italic word
      expect(find.text('Body fat'), findsOneWidget);
      expect(find.text('Rest day'), findsOneWidget);
      await tester.tap(find.text('Strength'));
      await tester.pumpAndSettle();
      expect(find.text('Duration'), findsOneWidget);
      expect(find.text('Med'), findsOneWidget);
      await tester.tap(find.text('Body fat'));
      await tester.pumpAndSettle();
      expect(find.text('Body fat (%)'), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await pumpScreen(tester, const InputScreen(), 'zh');
      expect(richText('告诉我\n你的身体'), findsOneWidget);
      expect(find.text('体脂率'), findsOneWidget);
      expect(find.text('休息日'), findsOneWidget);
      expect(find.text('生成角色'), findsOneWidget);
    });

    testWidgets('input has no gender toggle; gender comes from the profile (§8.2 #22)',
        (tester) async {
      for (final (lang, s) in [('en', en), ('zh', zh)]) {
        await pumpScreen(tester, const InputScreen(), lang);
        expect(find.text(s.genderFemale), findsNothing, reason: lang);
        expect(find.text(s.genderMale), findsNothing, reason: lang);
      }
    });
  });
}
