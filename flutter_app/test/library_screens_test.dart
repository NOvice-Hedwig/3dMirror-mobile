// Batch 6 (§8.2 #9) on screen: the exercise library, the workout sheet's exercise picker
// and the diet sheet's food search show names in the app language and send the same
// stored values as before. Also the workout sheet's suggestion under "Other" when the
// typed name is a preset sub-type.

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
import 'package:mirror_3d/core/theme/design_tokens.dart';
import 'package:mirror_3d/features/coach/exercise_library_screen.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/diet_log_sheet.dart';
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

/// Layout errors reported while [body] runs.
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
  return errors;
}

/// Opens [sheet] and checks that nothing overflows while it opens.
Future<void> openChecked(WidgetTester tester, Widget sheet, String lang,
    {double textScale = 1}) async {
  final errors = await layoutErrors(
      () => openSheet(tester, sheet, lang, textScale: textScale));
  expect(errors, isEmpty, reason: '$lang, font scale $textScale');
}

/// Enters [text] into the TextField labelled [label], scrolling it into view first.
Future<void> enter(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextField, label);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextField>(find.widgetWithText(TextField, label)).controller!.text;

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

    testWidgets('the Back link fits next to the centred title at font scale 2.0',
        (tester) async {
      for (final lang in ['en', 'zh']) {
        final errors = await layoutErrors(() => pumpLibrary(tester, lang, textScale: 2));
        expect(errors, isEmpty, reason: lang);
        final title = tester.getRect(find.text('LIBRARY'));
        final link = find.ancestor(
            of: find.byIcon(Icons.arrow_back_ios_new_rounded), matching: find.byType(Row)).first;
        final back = tester.getRect(link);
        expect(back.left, greaterThanOrEqualTo(0), reason: lang);
        expect(back.right, lessThanOrEqualTo(title.left), reason: lang);
        final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
        expect(title.center.dx, closeTo(screenWidth / 2, 0.5), reason: lang);
        expect(find.descendant(of: link, matching: find.text(lang == 'en' ? 'Back' : '返回')),
            findsOneWidget);
      }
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
    testWidgets('the muscle-group chips start at the left margin and scroll when they '
        "don't fit (§8.2 #33)", (tester) async {
      for (final scale in [1.0, 2.0]) {
        for (final lang in ['en', 'zh']) {
          final reason = '$lang, font scale $scale';
          await pumpLibrary(tester, lang, textScale: scale);
          final all = find.text(lang == 'en' ? 'All' : '全部');
          final last = find.text(lang == 'en' ? 'Core' : '核心');
          // Same left edge as the search field and the list.
          expect(tester.getTopLeft(all).dx, closeTo(MirrorSpacing.pagePad, 0.5), reason: reason);
          final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
          final lastRight = tester.getRect(last).right;
          if (lastRight > screenWidth) {
            await tester.drag(find.ancestor(of: all, matching: find.byType(SingleChildScrollView)),
                const Offset(-300, 0));
            await tester.pumpAndSettle();
            expect(tester.getRect(last).right, lessThan(lastRight), reason: reason);
          }
          expect(tester.takeException(), isNull, reason: reason);
        }
      }
    });
  });

  group('workout sheet: exercise picker', () {
    Future<void> open(WidgetTester tester, String lang, {double textScale = 1}) =>
        openChecked(tester, const WorkoutLogSheet(), lang, textScale: textScale);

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

  group('diet sheet: food search', () {
    testWidgets('English names; choosing one fills the name in English and saves 鸡胸肉',
        (tester) async {
      await openChecked(tester, const DietLogSheet(), 'en');
      await enter(tester, 'Search food', 'chicken');
      expect(find.text('Chicken breast'), findsOneWidget);
      expect(find.text('Fried chicken breast'), findsOneWidget);
      expect(find.text('鸡胸肉'), findsNothing);
      expect(find.text('165 kcal / 100g'), findsOneWidget);

      await tester.tap(find.text('Chicken breast'));
      await tester.pumpAndSettle();
      expect(fieldText(tester, 'Food name'), 'Chicken breast');
      await enter(tester, 'Grams', '200');
      expect(fieldText(tester, 'Calories *'), '330');

      final body = await saveAndCapture(tester, '/logs/diet');
      expect(body['food_name'], '鸡胸肉');
      expect(body['entry_method'], 'search');
      expect(body['calories'], 330);
    });

    testWidgets('in Chinese, an English query finds the food and saves its Chinese name',
        (tester) async {
      await openChecked(tester, const DietLogSheet(), 'zh');
      await enter(tester, '搜索食物', 'banana');
      await tester.tap(find.text('香蕉'));
      await tester.pumpAndSettle();
      expect(fieldText(tester, '食物名称'), '香蕉');
      await enter(tester, '卡路里 *', '90');
      final body = await saveAndCapture(tester, '/logs/diet');
      expect(body['food_name'], '香蕉');
    });

    testWidgets('typed by hand: a food label saves the Chinese name, anything else as typed',
        (tester) async {
      for (final (typed, stored) in [('  banana ', '香蕉'), ('BEEF (LEAN)', '牛肉（瘦）'),
                                     ('Chicken breast, grilled', 'Chicken breast, grilled')]) {
        requests.clear();
        await openChecked(tester, const DietLogSheet(), 'en');
        await tester.tap(find.text('Manual'));
        await tester.pumpAndSettle();
        await enter(tester, 'Food name', typed);
        await enter(tester, 'Calories *', '100');
        final body = await saveAndCapture(tester, '/logs/diet');
        expect(body['food_name'], stored, reason: typed);
        expect(body['entry_method'], 'manual');
      }
    });

    testWidgets('a chosen food whose name is then edited saves the edited name',
        (tester) async {
      await openChecked(tester, const DietLogSheet(), 'en');
      await enter(tester, 'Search food', 'salmon');
      await tester.tap(find.text('Salmon'));
      await tester.pumpAndSettle();
      await enter(tester, 'Food name', 'Salmon sashimi');
      await enter(tester, 'Grams', '100');
      final body = await saveAndCapture(tester, '/logs/diet');
      expect(body['food_name'], 'Salmon sashimi');
      expect(body['entry_method'], 'search');
      expect(body['calories'], 208);
    });

    testWidgets('no overflow in the results at font scale 2.0', (tester) async {
      for (final lang in ['en', 'zh']) {
        await openChecked(tester, const DietLogSheet(), lang, textScale: 2);
        final errors = await layoutErrors(() async {
          await enter(tester, lang == 'en' ? 'Search food' : '搜索食物', 'dumplings');
          final name = find.text(lang == 'en' ? 'Pork & cabbage dumplings' : '饺子（猪肉白菜）');
          expect(name, findsOneWidget, reason: lang);
          await tester.tap(name);
          await tester.pumpAndSettle();
        });
        expect(errors, isEmpty, reason: lang);
      }
    });
  });

  group('workout sheet: suggestion under "Other"', () {
    const suggestion = ValueKey('workout-other-suggestion');

    Future<void> typeOther(WidgetTester tester, String lang, String typed) async {
      await openChecked(tester, const WorkoutLogSheet(), lang);
      // The type chip comes first; the cardio sub-types also have an "Other" chip.
      await tester.tap(find.text(lang == 'en' ? 'Other' : '其他').first);
      await tester.pumpAndSettle();
      await enter(tester, lang == 'en' ? 'Activity name' : '运动名称', typed);
    }

    testWidgets('a matching name shows the suggestion; not tapped, it saves as typed',
        (tester) async {
      await typeOther(tester, 'en', 'table tennis');
      expect(find.text('Switch to Ball sports · Table tennis?'), findsOneWidget);
      final body = await saveAndCapture(tester, '/logs/workout');
      expect(body['type'], '其他');
      expect(body['sub_type'], 'table tennis');
    });

    testWidgets('tapping it switches to the type and sub-type', (tester) async {
      await typeOther(tester, 'en', 'Table Tennis ');
      await tester.ensureVisible(find.byKey(suggestion));
      await tester.tap(find.byKey(suggestion));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Activity name'), findsNothing);
      expect(find.text('Basketball'), findsOneWidget);    // the ball sports chips
      final body = await saveAndCapture(tester, '/logs/workout');
      expect(body['type'], '球类');
      expect(body['sub_type'], '乒乓球');
    });

    testWidgets('in Chinese, for a name in either language', (tester) async {
      await typeOther(tester, 'zh', '乒乓球');
      expect(find.text('改为 球类 · 乒乓球？'), findsOneWidget);
      await enter(tester, '运动名称', 'hiit');
      expect(find.text('改为 有氧 · HIIT？'), findsOneWidget);
      await tester.tap(find.byKey(suggestion));
      await tester.pumpAndSettle();
      final body = await saveAndCapture(tester, '/logs/workout');
      expect(body['type'], '有氧');
      expect(body['sub_type'], 'HIIT');
    });

    testWidgets('no suggestion for other names', (tester) async {
      await typeOther(tester, 'en', 'yoga');
      for (final typed in ['yoga', 'other', '其他', 'tennis elbow', '']) {
        await enter(tester, 'Activity name', typed);
        expect(find.byKey(suggestion), findsNothing, reason: typed);
      }
    });

    testWidgets('no overflow at font scale 2.0', (tester) async {
      for (final lang in ['en', 'zh']) {
        await openChecked(tester, const WorkoutLogSheet(), lang, textScale: 2);
        final errors = await layoutErrors(() async {
          final other = find.text(lang == 'en' ? 'Other' : '其他').first;
          await tester.ensureVisible(other);
          await tester.pumpAndSettle();
          await tester.tap(other);
          await tester.pumpAndSettle();
          await enter(tester, lang == 'en' ? 'Activity name' : '运动名称', 'reformer pilates');
          expect(find.byKey(suggestion), findsOneWidget, reason: lang);
        });
        expect(errors, isEmpty, reason: lang);
      }
    });
  });
}
