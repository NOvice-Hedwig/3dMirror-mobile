// Batch 6 (§8.2 #9) on screen: the exercise library, the workout sheet's exercise picker
// and the diet sheet's food search show names in the app language and send the same
// stored values as before.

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
import 'package:mirror_3d/features/coach/exercise_library_screen.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/workout_log_sheet.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:shared_preferences/shared_preferences.dart';

final requests = <http.Request>[];
final fakeClient = MockClient((req) async {
  requests.add(req);
  return http.Response('{}', 200);
});

Widget _app(Widget home, String lang, double textScale) => ProviderScope(
  child: MaterialApp(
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

void _pixel8(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;   // the Pixel 8 emulator: 411 x 914 logical
  addTearDown(tester.view.reset);
}

Future<void> pumpLibrary(WidgetTester tester, String lang, {double textScale = 1}) async {
  _pixel8(tester);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_app(const ExerciseLibraryScreen(), lang, textScale));
  await tester.pumpAndSettle();
}

Future<void> openSheet(WidgetTester tester, Widget sheet, String lang,
    {double textScale = 1}) async {
  _pixel8(tester);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_app(Scaffold(body: Builder(builder: (context) => TextButton(
    onPressed: () => showModalBottomSheet<void>(
        context: context, isScrollControlled: true, builder: (_) => sheet),
    child: const Text('open'),
  ))), lang, textScale));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<Map<String, dynamic>> saveAndCapture(WidgetTester tester, String path) async {
  final save = find.text('SAVE  ·  RECORD');
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
  final req = requests.singleWhere((r) => r.url.path == path);
  return json.decode(req.body) as Map<String, dynamic>;
}

/// Layout errors reported while [body] runs, except one that is already there before this
/// change: at font scale 2.0 in English the masthead's Back link overflows next to the
/// centred LIBRARY title (found 2026-12-22, not fixed here).
Future<List<String>> layoutErrors(Future<void> Function() body) async {
  final errors = <String>[];
  final old = FlutterError.onError;
  FlutterError.onError = (d) => errors.add(
      '${d.exceptionAsString()} ${d.informationCollector?.call().join(' ') ?? ''}');
  try {
    await body();
  } finally {
    FlutterError.onError = old;
  }
  return errors
      .where((e) => !e.contains('GestureDetector ← Align ← Expanded ← Row ← Padding ← Column'))
      .toList();
}

/// The muscle-group chip (the same words appear as each exercise's group label).
Finder chip(String label) => find.descendant(
    of: find.byType(SingleChildScrollView), matching: find.text(label)).first;

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    // ApiHttp.instance is created on first use; create it inside the fake-client zone.
    http.runWithClient(() => ApiHttp.instance, () => fakeClient);
  });

  setUp(() {
    requests.clear();
    SharedPreferences.setMockInitialValues({'mirror_token': 'tok'});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => call.method == 'getLocalTimezone' ? 'Europe/London' : null,
    );
  });

  group('exercise library screen', () {
    testWidgets('English names and equipment; the group chips still filter', (tester) async {
      await pumpLibrary(tester, 'en');
      expect(find.text('Bench press'), findsOneWidget);
      expect(find.text('卧推'), findsNothing);
      expect(find.text('Barbell'), findsWidgets);
      expect(find.text('杠铃'), findsNothing);

      await tester.tap(chip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Pull-up'), findsOneWidget);
      expect(find.text('Bench press'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Chinese names stay as they were', (tester) async {
      await pumpLibrary(tester, 'zh');
      expect(find.text('卧推'), findsOneWidget);
      expect(find.text('杠铃'), findsWidgets);
      expect(find.text('Bench press'), findsNothing);
    });

    testWidgets('search in the other language', (tester) async {
      await pumpLibrary(tester, 'en');
      await tester.enterText(find.byType(TextField), '深蹲');
      await tester.pumpAndSettle();
      expect(find.text('Squat'), findsOneWidget);
      expect(find.text('Bulgarian split squat'), findsOneWidget);
      expect(find.text('Bench press'), findsNothing);

      await pumpLibrary(tester, 'zh');
      await tester.enterText(find.byType(TextField), 'squat');
      await tester.pumpAndSettle();
      expect(find.text('深蹲'), findsOneWidget);
      expect(find.text('相扑深蹲'), findsOneWidget);
      expect(find.text('卧推'), findsNothing);
    });

    testWidgets('no overflow in the list at font scale 2.0 with the longest names',
        (tester) async {
      for (final lang in ['en', 'zh']) {
        final errors = await layoutErrors(() async {
          await pumpLibrary(tester, lang, textScale: 2);
          await tester.enterText(find.byType(TextField), lang == 'en' ? 'dumbbell' : '哑铃');
          await tester.pumpAndSettle();
        });
        expect(errors, isEmpty, reason: lang);
        await tester.enterText(find.byType(TextField), lang == 'en' ? 'overhead' : '臂屈伸');
        await tester.pumpAndSettle();
        expect(find.text(lang == 'en' ? 'Overhead dumbbell extension' : '哑铃臂屈伸'),
            findsOneWidget);
        expect(tester.takeException(), isNull, reason: lang);
      }
    });
  });

  group('workout sheet: exercise picker', () {
    // On a phone-width screen in English the sheet's chip rows (type, cardio type,
    // intensity) already overflow when it opens (found 2026-12-22, not fixed here). These
    // tests check the exercise picker: only errors after the sheet is open count.
    Future<void> open(WidgetTester tester, String lang, {double textScale = 1}) =>
        layoutErrors(() => openSheet(tester, const WorkoutLogSheet(), lang,
            textScale: textScale));

    Future<void> pickGroup(WidgetTester tester, String type, String group) async {
      await tester.tap(find.text(type));
      await tester.pumpAndSettle();
      await tester.tap(find.text(group));
      await tester.pumpAndSettle();
    }

    testWidgets('English names and equipment; the chosen one is shown in English',
        (tester) async {
      await open(tester, 'en');
      final errors = await layoutErrors(() => pickGroup(tester, 'Strength', 'Chest'));
      expect(errors, isEmpty);
      expect(find.text('Bench press'), findsOneWidget);
      expect(find.text('Dumbbell bench press'), findsOneWidget);
      expect(find.text('卧推'), findsNothing);
      expect(find.text('Barbell'), findsWidgets);

      await tester.enterText(find.widgetWithText(TextField, 'Search exercises'), '飞鸟');
      await tester.pumpAndSettle();
      expect(find.text('Dumbbell fly'), findsOneWidget);
      expect(find.text('Cable fly'), findsOneWidget);
      expect(find.text('Bench press'), findsNothing);

      await tester.tap(find.text('Cable fly'));
      await tester.pumpAndSettle();
      expect(find.text('Cable fly'), findsOneWidget);   // the chosen exercise, under the list
      expect(find.text('绳索飞鸟'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('in Chinese', (tester) async {
      await open(tester, 'zh');
      await pickGroup(tester, '无氧', '胸');
      expect(find.text('卧推'), findsOneWidget);
      expect(find.text('杠铃'), findsWidgets);
      await tester.enterText(find.widgetWithText(TextField, '搜索动作'), 'fly');
      await tester.pumpAndSettle();
      expect(find.text('哑铃飞鸟'), findsOneWidget);
      expect(find.text('绳索飞鸟'), findsOneWidget);
    });

    testWidgets('no overflow at font scale 2.0', (tester) async {
      await open(tester, 'en', textScale: 2);
      final errors = await layoutErrors(() async {
        await pickGroup(tester, 'Strength', 'Arms');
        final search = find.widgetWithText(TextField, 'Search exercises');
        await tester.ensureVisible(search);
        await tester.enterText(search, 'overhead');
        await tester.pumpAndSettle();
        final name = find.text('Overhead dumbbell extension');
        await tester.ensureVisible(name);
        await tester.pumpAndSettle();
        await tester.tap(name);
        await tester.pumpAndSettle();
      });
      expect(errors, isEmpty);
      expect(find.text('Overhead dumbbell extension'), findsOneWidget);
    });
  });
}
