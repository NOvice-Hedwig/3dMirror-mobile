// The five log sheets on a phone (Pixel 8 size, 411 x 914 logical) in both languages at
// font scale 1.0 and 2.0: no row overflows in any state of a sheet, and every workout type
// chip is on the screen without scrolling.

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
import 'package:mirror_3d/features/home/widgets/log_sheets/diet_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/health_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/sleep_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/supplement_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/workout_log_sheet.dart';
import 'package:mirror_3d/models/log_values.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _screenWidth = 1080 / 2.625;

final fakeClient = MockClient((req) async => http.Response('{}', 200));

/// Layout errors while [body] runs, each with the widgets above the one that overflowed.
Future<List<String>> layoutErrors(Future<void> Function() body) async {
  final errors = <String>[];
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    final creator = d.informationCollector?.call()
        .map((n) => n.toString()).firstWhere((l) => l.startsWith('debugCreator'),
            orElse: () => '') ?? '';
    errors.add('${d.exceptionAsString().split('\n').first} '
        '${creator.split(' ← ').take(9).join(' ← ')}');
  };
  try {
    await body();
  } finally {
    FlutterError.onError = old;
  }
  return errors;
}

Future<void> openSheet(WidgetTester tester, Widget sheet, String lang, double textScale) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(ProviderScope(child: MaterialApp(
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
    home: Scaffold(body: Builder(builder: (context) => TextButton(
      onPressed: () => showModalBottomSheet<void>(
          context: context, isScrollControlled: true, builder: (_) => sheet),
      child: const Text('open'),
    ))),
  )));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final f = find.text(text).first;
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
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

  for (final lang in ['en', 'zh']) {
    for (final scale in [1.0, 2.0]) {
      final s = lookupS(Locale(lang));
      final at = '$lang, font scale $scale';

      testWidgets('workout sheet: every type, no overflow ($at)', (tester) async {
        final errors = await layoutErrors(() async {
          await openSheet(tester, const WorkoutLogSheet(), lang, scale);
          for (final t in WorkoutLogType.all) {
            await tapText(tester, workoutTypeLabel(s, t));   // the type row comes first
            if (t == WorkoutLogType.strength) {
              await tapText(tester, muscleGroupLabel(s, MuscleGroupValue.shoulders));
              await tapText(tester, s.workoutAddSet);
              continue;
            }
            if (t == WorkoutLogType.other) {
              await enter(tester, find.widgetWithText(TextField, s.workoutOtherNameField),
                  'reformer pilates');
            }
            await tapText(tester, s.workoutIntensityHigh);
            final weight = find.byType(Switch);
            await tester.ensureVisible(weight);
            await tester.tap(weight);
            await tester.pumpAndSettle();
            await tapText(tester, s.editBtn);
            await tapText(tester, s.cancelBtn);
          }
        });
        expect(errors, isEmpty, reason: errors.join('\n'));
      });

      testWidgets('workout sheet: every type chip is on the screen ($at)', (tester) async {
        await layoutErrors(() => openSheet(tester, const WorkoutLogSheet(), lang, scale));
        for (final t in WorkoutLogType.all) {
          final chip = tester.getRect(find.text(workoutTypeLabel(s, t)).first);
          expect(chip.right, lessThanOrEqualTo(_screenWidth), reason: t);
        }
      });

      testWidgets('workout calorie row: label on the left, number and Edit on the right ($at)',
          (tester) async {
        await openSheet(tester, const WorkoutLogSheet(), lang, scale);
        final label = tester.getRect(find.text(s.workoutEstimatedBurn));
        final edit = tester.getRect(find.text(s.editBtn));
        final number = tester.getRect(find.text('300'));   // 30 min running, medium
        expect(label.left, closeTo(24, 1));
        if (number.top < label.bottom) {    // one line: Edit at the right, a gap after the label
          expect(edit.right, closeTo(_screenWidth - 24, 1));
          expect(number.left - label.right, greaterThanOrEqualTo(12));
        } else {                            // the number and Edit on the next line
          expect(number.left, closeTo(24, 1));
          expect(edit.right, lessThanOrEqualTo(_screenWidth - 24));
        }
      });

      testWidgets('sleep duration box spans the sheet ($at)', (tester) async {
        await openSheet(tester, const SleepLogSheet(), lang, scale);
        final box = tester.getRect(find.ancestor(
            of: find.textContaining(s.sleepDuration), matching: find.byType(Container)).first);
        expect(box.left, closeTo(24, 1));
        expect(box.right, closeTo(_screenWidth - 24, 1));
      });

      testWidgets('diet sheet: search and manual, no overflow ($at)', (tester) async {
        final errors = await layoutErrors(() async {
          await openSheet(tester, const DietLogSheet(), lang, scale);
          await tapText(tester, mealLabel(s, MealValue.snack));
          await enter(tester, find.widgetWithText(TextField, s.dietSearchFood), 'chicken');
          await tapText(tester, s.dietMethodManual);
        });
        expect(errors, isEmpty, reason: errors.join('\n'));
      });

      testWidgets('health sheet: period phase, symptoms and intensity, no overflow ($at)',
          (tester) async {
        final errors = await layoutErrors(() async {
          await openSheet(tester, const HealthLogSheet(), lang, scale);
          await tapText(tester, s.periodOngoing);
          await tapText(tester, symptomLabel(s, SymptomValue.moodSwings));
          await tapText(tester, s.periodIntensityModerate);
        });
        expect(errors, isEmpty, reason: errors.join('\n'));
      });

      testWidgets('sleep sheet: no overflow ($at)', (tester) async {
        final errors = await layoutErrors(
            () => openSheet(tester, const SleepLogSheet(), lang, scale));
        expect(errors, isEmpty, reason: errors.join('\n'));
      });

      testWidgets('supplement sheet: presets and a custom name, no overflow ($at)',
          (tester) async {
        final errors = await layoutErrors(() async {
          await openSheet(tester, const SupplementLogSheet(), lang, scale);
          await tapText(tester, supplementLabel(s, SupplementValue.proteinPowder));
          await enter(tester, find.byKey(const ValueKey('supplement-custom-name')),
              'Glutamine XL');
        });
        expect(errors, isEmpty, reason: errors.join('\n'));
      });
    }
  }
}
