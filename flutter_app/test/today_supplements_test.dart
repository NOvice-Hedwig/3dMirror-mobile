// Today's supplements: the Home prompt, the supplement log sheet (TODAY · PLANNED, opening
// with one supplement selected, typed preset names, no reminder controls) and the LOG action
// on the plan screen, against one fake server that marks logged names done.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/core/l10n/log_value_labels.dart';
import 'package:mirror_3d/core/theme/app_theme.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/_sheet_base.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/supplement_log_sheet.dart';
import 'package:mirror_3d/features/supplements/supplement_plan_screen.dart';
import 'package:mirror_3d/features/supplements/today_supplements_prompt.dart';
import 'package:mirror_3d/models/supplement_plan.dart';
import 'package:mirror_3d/providers/supplement_provider.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:mirror_3d/services/api/supplement_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object? body, [int status = 200]) => http.Response.bytes(
    utf8.encode(json.encode(body)), status, headers: {'content-type': 'application/json'});

/// The backend for one account: a plan (all items planned today unless [notToday]), and
/// /logs/supplements, whose names count as logged today (trimmed, case ignored).
class FakeServer {
  FakeServer(this.plan, {this.notToday = const {}, Set<String>? logged})
      : logged = logged ?? {};
  final List<String> plan;
  final Set<String> notToday;
  final Set<String> logged;
  bool todayFails = false;
  final logBodies = <List<Map<String, dynamic>>>[];

  static String _key(String s) => cleanSupplementName(s).toLowerCase();

  Future<http.Response> handle(http.Request r) async {
    switch (r.url.path) {
      case '/logs/supplements':
        final body = (json.decode(r.body) as List).cast<Map<String, dynamic>>();
        logBodies.add(body);
        logged.addAll([for (final e in body) _key(e['name'] as String)]);
        return _json({'count': body.length}, 201);
      case '/supplements/today':
        if (todayFails) return _json({'detail': 'boom'}, 500);
        return _json({'date': '2026-12-10', 'items': [
          for (final (i, name) in plan.indexed)
            if (!notToday.contains(name))
              {'id': 'p$i', 'supplement': name, 'done': logged.contains(_key(name))},
        ]});
      case '/supplements/plan':
        return _json([
          for (final (i, name) in plan.indexed)
            {'id': 'p$i', 'supplement': name,
             'days_of_week': notToday.contains(name) ? [7] : kEveryDay},
        ]);
      default:
        return _json({}, 200);
    }
  }
}

late FakeServer server;
final fakeClient = MockClient((r) => server.handle(r));

Widget _app(Widget home, String lang, {double textScale = 1}) => ProviderScope(
  overrides: [supplementApiProvider.overrideWithValue(SupplementApi(fakeClient))],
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

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;   // the Pixel 8 emulator: 411 x 914 logical
  addTearDown(tester.view.reset);
}

/// A screen with an "open" button that opens the log sheet like the + button does.
Future<void> openSheet(WidgetTester tester, String lang, {String? initial}) async {
  _phone(tester);
  await tester.pumpWidget(_app(Scaffold(body: Builder(builder: (context) => Center(
    child: TextButton(
      onPressed: () => showSupplementLogSheet(context, initialSupplement: initial),
      child: const Text('open'),
    ),
  ))), lang));
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// Home's layout: a Stack that fills the screen, with something tappable underneath.
int underneathTaps = 0;
Future<void> pumpHome(WidgetTester tester, String lang, {double textScale = 1}) async {
  _phone(tester);
  underneathTaps = 0;
  await tester.pumpWidget(_app(Scaffold(body: Stack(fit: StackFit.expand, children: [
    Center(child: TextButton(onPressed: () => underneathTaps++, child: const Text('avatar'))),
    const TodaySupplementsPrompt(),
  ])), lang, textScale: textScale));
  await tester.pumpAndSettle();
}

bool chipSelected(WidgetTester tester, String label, {int index = 0}) =>
    tester.widgetList<MirrorChip>(find.widgetWithText(MirrorChip, label))
        .elementAt(index).selected;

Future<List<Map<String, dynamic>>> save(WidgetTester tester) async {
  await tester.tap(find.text('SAVE  ·  RECORD'));
  await tester.pumpAndSettle();
  return server.logBodies.last;
}

const _prompt = ValueKey('today-supplements-prompt');
const _planned = ValueKey('supplement-today-planned');

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    // LogApi uses ApiHttp.instance, created on first use: create it on the fake client.
    http.runWithClient(() => ApiHttp.instance, () => fakeClient);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'mirror_token': 't', 'mirror_user_id': 'u1'});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Asia/Shanghai' : null,
    );
  });

  group('Home prompt', () {
    testWidgets('shows only today\'s planned supplements not logged yet', (tester) async {
      server = FakeServer(['肌酸', 'Glutamine XL', '鱼油', '镁'],
          notToday: {'镁'}, logged: {'鱼油'});
      await pumpHome(tester, 'en');
      expect(find.byKey(_prompt), findsOneWidget);
      expect(find.text('TODAY  ·  SUPPLEMENTS'), findsOneWidget);
      expect(find.text('Creatine'), findsOneWidget);
      expect(find.text('Glutamine XL'), findsOneWidget);
      expect(find.text('Fish oil'), findsNothing);     // logged
      expect(find.text('Magnesium'), findsNothing);    // not planned today
    });

    testWidgets('in Chinese', (tester) async {
      server = FakeServer(['肌酸', 'Glutamine XL']);
      await pumpHome(tester, 'zh');
      expect(find.text('TODAY  ·  SUPPLEMENTS'), findsOneWidget);   // overlines stay English
      expect(find.text('肌酸'), findsOneWidget);
      expect(find.text('Glutamine XL'), findsOneWidget);
    });

    for (final (name, make) in <(String, FakeServer Function())>[
      ('no plan', () => FakeServer([])),
      ('everything logged', () => FakeServer(['肌酸'], logged: {'肌酸'})),
      ('nothing planned today', () => FakeServer(['肌酸'], notToday: {'肌酸'})),
      ('the list failed to load', () => FakeServer(['肌酸'])..todayFails = true),
    ]) {
      testWidgets('hidden, and not in the way, when $name', (tester) async {
        server = make();
        await pumpHome(tester, 'en');
        expect(find.byKey(_prompt), findsNothing);
        expect(find.text('TODAY  ·  SUPPLEMENTS'), findsNothing);
        // Home's Stack stretches non-positioned children: the hidden prompt must not cover it.
        await tester.tap(find.text('avatar'));
        expect(underneathTaps, 1);
      });
    }

    testWidgets('tap: the sheet opens with that supplement; Save logs it and the prompt '
        'drops it', (tester) async {
      server = FakeServer(['肌酸', 'Glutamine XL']);
      await pumpHome(tester, 'en');
      await tester.tap(find.text('Creatine'));
      await tester.pumpAndSettle();
      expect(find.text('SUPPLEMENT  ·  LOG'), findsOneWidget);
      // Only the tapped one is selected (in TODAY · PLANNED and among the presets).
      expect(chipSelected(tester, 'Creatine'), isTrue);
      expect(chipSelected(tester, 'Creatine', index: 1), isTrue);
      expect(chipSelected(tester, 'Glutamine XL'), isFalse);
      expect(await save(tester), [{'name': '肌酸'}]);
      expect(find.text('SUPPLEMENT  ·  LOG'), findsNothing);
      expect(find.descendant(of: find.byKey(_prompt), matching: find.text('Creatine')),
          findsNothing);
      expect(find.text('Glutamine XL'), findsOneWidget);
    });

    testWidgets('tap a custom name: it is in the name field, with the dosage typed',
        (tester) async {
      server = FakeServer(['肌酸', 'Glutamine XL']);
      await pumpHome(tester, 'en');
      await tester.tap(find.text('Glutamine XL'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Glutamine XL'), findsOneWidget);
      expect(chipSelected(tester, 'Creatine'), isFalse);
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-dosage')), '5 g');
      expect(await save(tester), [{'name': 'Glutamine XL', 'dosage': '5 g'}]);
      // Logged: the prompt is gone once both are done.
      await tester.tap(find.text('Creatine'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.byKey(_prompt), findsNothing);
    });

    for (final lang in ['en', 'zh']) {
      testWidgets('no overflow at font scale 2.0 ($lang)', (tester) async {
        server = FakeServer(['肌酸', 'Glutamine XL extra strength', '维生素D', '胶原蛋白']);
        await pumpHome(tester, lang, textScale: 2.0);
        expect(find.byKey(_prompt), findsOneWidget);
        expect(tester.takeException(), isNull);
        // The strip stays inside the screen, above the + button area.
        final rect = tester.getRect(find.byKey(_prompt));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(411.5));
        expect(rect.top, greaterThan(0));
      });
    }
  });

  group('log sheet', () {
    testWidgets('has no reminder controls and sends no reminder fields', (tester) async {
      server = FakeServer([]);
      await openSheet(tester, 'en');
      expect(find.text('REMINDER  ·  TIME'), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.text('Choose a time'), findsNothing);
      await tester.tap(find.text('Zinc'));
      await tester.pump();
      final body = await save(tester);
      expect(body, [{'name': '锌'}]);
    });

    testWidgets('from the + button: today\'s planned and not logged start selected',
        (tester) async {
      server = FakeServer(['肌酸', 'Glutamine XL', '鱼油'], logged: {'鱼油'});
      await openSheet(tester, 'en');
      expect(find.text('TODAY  ·  PLANNED'), findsOneWidget);
      final planned = find.byKey(_planned);
      expect(find.descendant(of: planned, matching: find.text('Creatine')), findsOneWidget);
      expect(find.descendant(of: planned, matching: find.text('Glutamine XL')), findsOneWidget);
      expect(find.descendant(of: planned, matching: find.text('Fish oil')), findsNothing);
      expect(chipSelected(tester, 'Creatine'), isTrue);
      expect(chipSelected(tester, 'Glutamine XL'), isTrue);
      // Unselect one, then save.
      await tester.tap(find.text('Glutamine XL'));
      await tester.pump();
      expect(await save(tester), [{'name': '肌酸'}]);
    });

    testWidgets('in Chinese', (tester) async {
      server = FakeServer(['肌酸']);
      await openSheet(tester, 'zh');
      expect(find.text('TODAY  ·  PLANNED'), findsOneWidget);   // overlines stay English
    });

    testWidgets('no plan, or it failed to load: no TODAY · PLANNED, nothing selected',
        (tester) async {
      server = FakeServer(['肌酸'])..todayFails = true;
      await openSheet(tester, 'en');
      expect(find.byKey(_planned), findsNothing);
      expect(chipSelected(tester, 'Creatine'), isFalse);
    });

    testWidgets('typing "creatine " in English selects the preset and logs 肌酸 with the dosage',
        (tester) async {
      server = FakeServer([]);
      await openSheet(tester, 'en');
      expect(chipSelected(tester, 'Creatine'), isFalse);
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-name')), 'creatine ');
      await tester.pump();
      expect(chipSelected(tester, 'Creatine'), isTrue);
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-dosage')), '5 g');
      expect(await save(tester), [{'name': '肌酸', 'dosage': '5 g'}]);
    });

    testWidgets('typing an English label in the Chinese app, or the Chinese value, also maps',
        (tester) async {
      server = FakeServer([]);
      await openSheet(tester, 'zh');
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-name')), 'FISH OIL');
      await tester.pump();
      expect(chipSelected(tester, '鱼油'), isTrue);
      expect(await save(tester), [{'name': '鱼油'}]);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-name')), ' 肌酸 ');
      expect(await save(tester), [{'name': '肌酸'}]);
    });

    testWidgets('a typed preset that is also selected is logged once; other names as typed',
        (tester) async {
      server = FakeServer([]);
      await openSheet(tester, 'en');
      await tester.tap(find.text('Creatine'));
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-name')), 'Creatine');
      await tester.pump();
      expect(await save(tester), [{'name': '肌酸'}]);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('supplement-custom-name')), '  Creatine   monohydrate ');
      expect(await save(tester), [{'name': 'Creatine monohydrate'}]);
    });

    testWidgets('a planned custom name, selected and typed, is logged once', (tester) async {
      server = FakeServer(['Glutamine XL']);
      await openSheet(tester, 'en');
      expect(chipSelected(tester, 'Glutamine XL'), isTrue);
      await tester.enterText(
          find.byKey(const ValueKey('supplement-custom-name')), 'glutamine xl');
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-dosage')), '2 caps');
      expect(await save(tester), [{'name': 'Glutamine XL', 'dosage': '2 caps'}]);
    });

    testWidgets('tapping a chip the typed name selected clears the name', (tester) async {
      server = FakeServer([]);
      await openSheet(tester, 'en');
      await tester.enterText(find.byKey(const ValueKey('supplement-custom-name')), 'zinc');
      await tester.pump();
      expect(chipSelected(tester, 'Zinc'), isTrue);
      await tester.tap(find.text('Zinc'));
      await tester.pump();
      expect(chipSelected(tester, 'Zinc'), isFalse);
      expect(find.widgetWithText(TextField, 'zinc'), findsNothing);
    });
  });

  group('plan screen', () {
    Future<void> pumpPlan(WidgetTester tester, String lang) async {
      _phone(tester);
      await tester.pumpWidget(_app(const SupplementPlanScreen(), lang));
      await tester.pumpAndSettle();
    }

    testWidgets('LOG on today\'s not logged, "Logged today" on logged, nothing on other days',
        (tester) async {
      server = FakeServer(['肌酸', 'Glutamine XL', '镁'], notToday: {'镁'},
          logged: {'glutamine xl'});
      await pumpPlan(tester, 'en');
      expect(find.byKey(const ValueKey('supplement-log-p0')), findsOneWidget);
      expect(find.text('LOG'), findsOneWidget);
      expect(find.text('Logged today'), findsOneWidget);
      expect(find.byKey(const ValueKey('supplement-log-p2')), findsNothing);

      await tester.tap(find.text('LOG'));
      await tester.pumpAndSettle();
      expect(find.text('SUPPLEMENT  ·  LOG'), findsOneWidget);
      expect(chipSelected(tester, 'Creatine'), isTrue);
      expect(await save(tester), [{'name': '肌酸'}]);
      expect(find.text('LOG'), findsNothing);
      expect(find.text('Logged today'), findsNWidgets(2));
    });

    testWidgets('in Chinese', (tester) async {
      server = FakeServer(['肌酸', '镁'], logged: {'镁'});
      await pumpPlan(tester, 'zh');
      expect(find.text('记录'), findsOneWidget);
      expect(find.text('今日已记录'), findsOneWidget);
    });

    testWidgets('adding: a typed preset label shows its chip selected', (tester) async {
      server = FakeServer([]);
      await pumpPlan(tester, 'en');
      await tester.tap(find.text('+ Add a supplement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('supplement-plan-custom')), 'creatine ');
      await tester.pump();
      expect(chipSelected(tester, 'Creatine'), isTrue);
      await tester.enterText(find.byKey(const ValueKey('supplement-plan-custom')), 'creatine x');
      await tester.pump();
      expect(chipSelected(tester, 'Creatine'), isFalse);
    });
  });
}
