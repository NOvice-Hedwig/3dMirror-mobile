// The supplement plan ("my supplements"): the API model, preset matching for typed names,
// error texts, the plan screen and the Me row, in both languages.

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
import 'package:mirror_3d/core/l10n/error_text.dart';
import 'package:mirror_3d/core/l10n/log_value_labels.dart';
import 'package:mirror_3d/core/router/app_router.dart';
import 'package:mirror_3d/core/theme/app_theme.dart';
import 'package:mirror_3d/features/me/me_screen.dart';
import 'package:mirror_3d/features/supplements/supplement_plan_screen.dart';
import 'package:mirror_3d/models/log_values.dart';
import 'package:mirror_3d/models/supplement_plan.dart';
import 'package:mirror_3d/providers/profile_provider.dart';
import 'package:mirror_3d/providers/supplement_provider.dart';
import 'package:mirror_3d/services/api/profile_api.dart';
import 'package:mirror_3d/services/api/supplement_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object? body, [int status = 200]) => http.Response.bytes(
    utf8.encode(json.encode(body)), status, headers: {'content-type': 'application/json'});

/// The plan endpoints over an in-memory plan, with the server's duplicate rule
/// (cleaned, case ignored) and limit; /supplements/today marks [logged] names done.
class FakeSupplementBackend {
  FakeSupplementBackend([List<Map<String, dynamic>>? plan]) : plan = plan ?? [];
  final List<Map<String, dynamic>> plan;
  Set<String> logged = {};
  List<int> todayWeekday = [1];
  final requests = <String>[];
  final bodies = <Map<String, dynamic>>[];
  int _next = 0;

  static String _key(String s) => cleanSupplementName(s).toLowerCase();

  http.Response? _conflict(String supplement, [String? exceptId]) {
    final clash = plan.any((p) => p['id'] != exceptId && _key(p['supplement']) == _key(supplement));
    return clash
        ? _json({'detail': '该补剂已在计划中', 'code': 'supplement_plan_duplicate'}, 409)
        : null;
  }

  SupplementApi get api => SupplementApi(MockClient((r) async {
    final path = r.url.path;
    requests.add('${r.method} $path');
    if (r.body.isNotEmpty) bodies.add(json.decode(r.body) as Map<String, dynamic>);
    if (path == '/supplements/today') {
      return _json({'date': '2026-12-07', 'items': [
        for (final p in plan)
          if ((p['days_of_week'] as List).any(todayWeekday.contains))
            {'id': p['id'], 'supplement': p['supplement'],
             'done': logged.contains(_key(p['supplement']))},
      ]});
    }
    if (path == '/supplements/plan' && r.method == 'GET') return _json(plan);
    if (path == '/supplements/plan' && r.method == 'POST') {
      final b = bodies.last;
      if (plan.length >= kSupplementPlanMax) {
        return _json({'detail': '补剂计划最多 20 项', 'code': 'supplement_plan_limit'}, 409);
      }
      final conflict = _conflict(b['supplement']);
      if (conflict != null) return conflict;
      final item = {'id': 'p${_next++}', 'supplement': b['supplement'],
                    'days_of_week': b['days_of_week']};
      plan.add(item);
      return _json(item, 201);
    }
    final id = path.split('/').last;
    final i = plan.indexWhere((p) => p['id'] == id);
    if (i < 0) {
      return _json({'detail': '补剂计划项不存在', 'code': 'supplement_plan_not_found'}, 404);
    }
    if (r.method == 'DELETE') {
      plan.removeAt(i);
      return http.Response('', 204);
    }
    final b = bodies.last;
    final conflict = _conflict(b['supplement'], id);
    if (conflict != null) return conflict;
    plan[i] = {...plan[i], ...b};
    return _json(plan[i]);
  }));
}

Map<String, dynamic> item(String id, String supplement, [List<int> days = kEveryDay]) =>
    {'id': id, 'supplement': supplement, 'days_of_week': days};

Widget _app(Widget home, String lang, List<Override> overrides, {double textScale = 1}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: MirrorTheme.light,
        locale: Locale(lang),
        supportedLocales: const [Locale('zh'), Locale('en')],
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    );

Future<void> pumpPlan(WidgetTester tester, FakeSupplementBackend backend, String lang,
    {double textScale = 1}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;   // the Pixel 8 emulator: 411 x 914 logical
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(const SupplementPlanScreen(), lang,
      [supplementApiProvider.overrideWithValue(backend.api)], textScale: textScale));
  await tester.pumpAndSettle();
}

Future<void> tapSave(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('supplement-plan-save')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({'mirror_token': 't', 'mirror_user_id': 'u1'}));

  group('model', () {
    test('plan item and today JSON', () {
      final p = SupplementPlanItem.fromJson(item('a', '肌酸', [1, 3]));
      expect((p.id, p.supplement, p.everyDay), ('a', '肌酸', false));
      expect(p.daysOfWeek, [1, 3]);
      expect(SupplementPlanItem.fromJson(item('b', 'x')).everyDay, isTrue);

      final t = TodaySupplements.fromJson({'date': '2026-12-07', 'items': [
        {'id': 'a', 'supplement': '肌酸', 'done': true},
        {'id': 'b', 'supplement': 'Glutamine XL', 'done': false},
      ]});
      expect(t.date, '2026-12-07');
      expect([for (final i in t.notLogged) i.supplement], ['Glutamine XL']);
    });

    test('limits match the server', () {
      expect(kSupplementPlanMax, 20);
      expect(kSupplementNameMax, 50);
    });
  });

  group('typed names', () {
    test('a preset label in either language, any case and spacing, gives the preset', () {
      expect(supplementPresetFor('creatine '), SupplementValue.creatine);
      expect(supplementPresetFor('  CREATINE'), SupplementValue.creatine);
      expect(supplementPresetFor('肌酸'), SupplementValue.creatine);
      expect(supplementPresetFor(' 肌酸 '), SupplementValue.creatine);
      expect(supplementPresetFor('fish   oil'), SupplementValue.fishOil);
      expect(supplementPresetFor('Vitamin d'), SupplementValue.vitaminD);
      expect(supplementPresetFor('维生素d'), SupplementValue.vitaminD);
      expect(supplementPresetFor('protein powder'), SupplementValue.proteinPowder);
    });

    test('every preset is found by its value and both labels', () {
      final zh = lookupS(const Locale('zh')), en = lookupS(const Locale('en'));
      for (final v in SupplementValue.all) {
        expect(supplementPresetFor(v), v);
        expect(supplementPresetFor(supplementLabel(zh, v)), v);
        expect(supplementPresetFor(supplementLabel(en, v).toUpperCase()), v);
      }
    });

    test('anything else stays a custom name', () {
      expect(supplementPresetFor('Glutamine XL'), isNull);
      expect(supplementPresetFor('Creatine monohydrate'), isNull);
      expect(supplementPresetFor('vitamin'), isNull);
      expect(supplementPresetFor(''), isNull);
      expect(supplementPresetFor('   '), isNull);
    });

    test('cleanSupplementName trims and folds whitespace', () {
      expect(cleanSupplementName('  Glutamine \n  XL '), 'Glutamine XL');
      expect(cleanSupplementName('   '), '');
    });
  });

  test('error codes have text in both languages', () {
    for (final s in [lookupS(const Locale('zh')), lookupS(const Locale('en'))]) {
      for (final code in [ErrorCode.supplementPlanDuplicate, ErrorCode.supplementPlanLimit,
                          ErrorCode.supplementPlanNotFound]) {
        expect(errorCodeText(s, code), isNotNull, reason: code);
      }
    }
    expect(errorCodeText(lookupS(const Locale('en')), ErrorCode.supplementPlanLimit),
        'You can plan up to 20 supplements');
    expect(errorCodeText(lookupS(const Locale('zh')), ErrorCode.supplementPlanDuplicate),
        '该补剂已在计划中');
  });

  group('plan screen', () {
    testWidgets('lists presets by label, custom names as typed, and the days', (tester) async {
      await pumpPlan(tester, FakeSupplementBackend([
        item('a', '肌酸'), item('b', 'Glutamine XL', [1, 3, 5])]), 'en');
      expect(find.text('MY  SUPPLEMENTS'), findsOneWidget);
      expect(find.text('Creatine'), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
      expect(find.text('Glutamine XL'), findsOneWidget);
      expect(find.text('Mon · Wed · Fri'), findsOneWidget);
      expect(find.text('+ Add a supplement'), findsOneWidget);
    });

    testWidgets('in Chinese', (tester) async {
      await pumpPlan(tester, FakeSupplementBackend([
        item('a', '肌酸'), item('b', 'Glutamine XL', [6, 7])]), 'zh');
      expect(find.text('MY  SUPPLEMENTS'), findsOneWidget);   // overlines stay English
      expect(find.text('肌酸'), findsOneWidget);
      expect(find.text('每天'), findsOneWidget);
      expect(find.text('周六 · 周日'), findsOneWidget);
      expect(find.text('+ 添加补剂'), findsOneWidget);
    });

    testWidgets('reloads when the app returns to the foreground', (tester) async {
      final backend = FakeSupplementBackend([item('a', '肌酸')]);
      await pumpPlan(tester, backend, 'en');
      expect(find.text('Glutamine XL'), findsNothing);

      backend.plan.add(item('b', 'Glutamine XL'));    // changed on another device
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden,
                           AppLifecycleState.paused, AppLifecycleState.hidden,
                           AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text('Glutamine XL'), findsOneWidget);
      expect(find.text('Creatine'), findsOneWidget);
    });

    testWidgets('empty plan', (tester) async {
      await pumpPlan(tester, FakeSupplementBackend(), 'en');
      expect(find.text('No supplements planned yet'), findsOneWidget);
    });

    testWidgets('adding: typing "creatine " in English stores the preset 肌酸, every day',
        (tester) async {
      final backend = FakeSupplementBackend();
      await pumpPlan(tester, backend, 'en');
      await tester.tap(find.text('+ Add a supplement'));
      await tester.pumpAndSettle();
      expect(find.text('Add a supplement'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('supplement-plan-custom')), 'creatine ');
      await tapSave(tester);
      expect(backend.bodies.last, {'supplement': '肌酸', 'days_of_week': kEveryDay});
      expect(find.text('Add a supplement'), findsNothing);    // sheet closed
      expect(find.text('Creatine'), findsOneWidget);          // listed by its label
    });

    testWidgets('adding a custom name on some days', (tester) async {
      final backend = FakeSupplementBackend();
      await pumpPlan(tester, backend, 'en');
      await tester.tap(find.text('+ Add a supplement'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('supplement-plan-custom')), '  Glutamine   XL ');
      for (final day in ['Tue', 'Thu', 'Sat', 'Sun']) {
        await tester.tap(find.text(day));
      }
      await tester.pump();
      await tapSave(tester);
      expect(backend.bodies.last, {'supplement': 'Glutamine XL', 'days_of_week': [1, 3, 5]});
      expect(find.text('Mon · Wed · Fri'), findsOneWidget);
    });

    testWidgets('choosing a preset chip, in Chinese', (tester) async {
      final backend = FakeSupplementBackend();
      await pumpPlan(tester, backend, 'zh');
      await tester.tap(find.text('+ 添加补剂'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('鱼油'));
      await tester.pump();
      await tapSave(tester);
      expect(backend.bodies.last, {'supplement': '鱼油', 'days_of_week': kEveryDay});
    });

    testWidgets('nothing chosen, or no day: says why and sends nothing', (tester) async {
      final backend = FakeSupplementBackend();
      await pumpPlan(tester, backend, 'en');
      await tester.tap(find.text('+ Add a supplement'));
      await tester.pumpAndSettle();
      await tapSave(tester);
      expect(find.text('Choose or enter a supplement'), findsOneWidget);
      await tester.tap(find.text('Zinc'));
      for (final day in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) {
        await tester.tap(find.text(day));
      }
      await tester.pump();
      await tapSave(tester);
      expect(find.text('Choose at least one day'), findsOneWidget);
      expect(backend.requests.where((r) => r.startsWith('POST')), isEmpty);
      // "Every day" selects all days again.
      await tester.tap(find.text('Every day').last);
      await tester.pump();
      await tapSave(tester);
      expect(backend.bodies.last, {'supplement': '锌', 'days_of_week': kEveryDay});
    });

    testWidgets('a duplicate is refused with the reason, and the sheet stays open',
        (tester) async {
      final backend = FakeSupplementBackend([item('a', 'Glutamine XL')]);
      await pumpPlan(tester, backend, 'en');
      await tester.tap(find.text('+ Add a supplement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('supplement-plan-custom')), 'glutamine xl');
      await tapSave(tester);
      expect(find.text('This supplement is already in your plan'), findsOneWidget);
      expect(find.text('Add a supplement'), findsOneWidget);
      expect(backend.plan, hasLength(1));
    });

    testWidgets('at the limit, the add button is replaced by the limit', (tester) async {
      await pumpPlan(tester, FakeSupplementBackend([
        for (var i = 0; i < kSupplementPlanMax; i++) item('p$i', 'S$i')]), 'en');
      await tester.scrollUntilVisible(find.text('You can plan up to 20 supplements'), 300);
      expect(find.text('+ Add a supplement'), findsNothing);
    });

    testWidgets('editing changes the days; deleting removes the item', (tester) async {
      final backend = FakeSupplementBackend([item('a', '肌酸'), item('b', 'Glutamine XL')]);
      await pumpPlan(tester, backend, 'en');
      await tester.tap(find.text('Creatine'));
      await tester.pumpAndSettle();
      expect(find.text('Edit supplement'), findsOneWidget);
      await tester.tap(find.text('Sun'));
      await tester.pump();
      await tapSave(tester);
      expect(backend.requests, contains('PATCH /supplements/plan/a'));
      expect(backend.bodies.last, {'supplement': '肌酸', 'days_of_week': [1, 2, 3, 4, 5, 6]});
      expect(find.text('Mon · Tue · Wed · Thu · Fri · Sat'), findsOneWidget);

      await tester.tap(find.text('Glutamine XL'));
      await tester.pumpAndSettle();
      // A custom name is shown in the field for editing.
      expect(find.widgetWithText(TextField, 'Glutamine XL'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(backend.requests, contains('DELETE /supplements/plan/b'));
      expect(find.text('Glutamine XL'), findsNothing);
    });

    for (final lang in ['en', 'zh']) {
      testWidgets('no overflow at font scale 2.0 ($lang)', (tester) async {
        await pumpPlan(tester, FakeSupplementBackend([
          item('a', '肌酸', [1, 2, 3, 4, 5, 6]), item('b', 'Glutamine XL extra strength')]),
          lang, textScale: 2.0);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.byKey(const ValueKey('supplement-plan-add')), 200);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('supplement-plan-add')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('supplement-plan-save')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Me row', () {
    Future<void> pumpMe(WidgetTester tester, FakeSupplementBackend backend, String lang) async {
      tester.view.physicalSize = const Size(1200, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final profile = ProfileApi(MockClient((_) async => _json(
          {'id': 'u1', 'phone': '+8613800138001', 'onboarded': true})));
      await tester.pumpWidget(_app(const MeScreen(), lang, [
        supplementApiProvider.overrideWithValue(backend.api),
        profileApiProvider.overrideWithValue(profile),
      ]));
      await tester.pumpAndSettle();
    }

    testWidgets('how many are left today, in both languages', (tester) async {
      final backend = FakeSupplementBackend(
          [item('a', '肌酸'), item('b', 'Glutamine XL'), item('c', '镁', [2])]);
      await pumpMe(tester, backend, 'en');
      expect(find.text('MY  ·  SUPPLEMENTS'), findsOneWidget);
      expect(find.text('2 left to log today'), findsOneWidget);
      await pumpMe(tester, backend..logged = {'肌酸'}, 'zh');
      expect(find.text('MY  ·  SUPPLEMENTS'), findsOneWidget);
      expect(find.text('今日还有 1 种未记录'), findsOneWidget);
    });

    testWidgets('one left, all logged, and nothing planned today', (tester) async {
      final backend = FakeSupplementBackend([item('a', '肌酸'), item('b', '镁', [2])]);
      await pumpMe(tester, backend, 'en');
      expect(find.text('1 left to log today'), findsOneWidget);
      await pumpMe(tester, backend..logged = {'肌酸'}, 'en');
      expect(find.text('All logged today'), findsOneWidget);
      await pumpMe(tester, FakeSupplementBackend([item('b', '镁', [2])]), 'en');
      expect(find.text('Plan what you take, and on which days'), findsOneWidget);
    });

    testWidgets('opens the plan screen', (tester) async {
      tester.view.physicalSize = const Size(1200, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => const MeScreen()),
        GoRoute(path: MirrorRoute.supplements, builder: (_, __) => const SupplementPlanScreen()),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          supplementApiProvider.overrideWithValue(FakeSupplementBackend([item('a', '肌酸')]).api),
          profileApiProvider.overrideWithValue(ProfileApi(MockClient((_) async => _json(
              {'id': 'u1', 'phone': '+8613800138001', 'onboarded': true})))),
        ],
        child: MaterialApp.router(
          theme: MirrorTheme.light,
          locale: const Locale('en'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('me-supplements')));
      await tester.pumpAndSettle();
      expect(find.byType(SupplementPlanScreen), findsOneWidget);
      expect(find.text('Creatine'), findsOneWidget);
    });
  });
}
