// The Home + menu on a phone (Pixel 8 size, 411 x 914 logical) in both languages at font
// scale 1.0 and 2.0 (§8.2 #32): every button and its label stay on the screen, the fan keeps
// its shape (moved sideways as a whole when needed), and each button opens its sheet.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/features/home/widgets/fab_button.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/diet_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/health_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/sleep_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/supplement_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/workout_log_sheet.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _screenWidth = 1080 / 2.625;
const _margin = 8.0;
// The fan's geometry in fab_button.dart: angles from 12 o'clock, radius in dp.
const _angles = [-72.0, -36.0, 0.0, 36.0, 72.0];
const _radius = 110.0;

final fakeClient = MockClient((req) async => http.Response('{}', 200));

/// Pumps the + button where Home puts it (`right: 115, bottom: 88`, or [right]) and opens it.
Future<void> openFan(WidgetTester tester, String lang, double textScale,
    {double right = 115}) async {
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
    home: Scaffold(body: Stack(children: [
      Positioned(bottom: 88, right: right, child: const HomeFABButton()),
    ])),
  )));
  await tester.tap(find.text('+'));
  await tester.pumpAndSettle();
}

/// The fan button (circle and label) whose label is [label].
Finder fanButton(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(GestureDetector)).first;

Finder fanCircle(String label) =>
    find.descendant(of: fanButton(label), matching: find.byType(Container)).first;

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    http.runWithClient(() => ApiHttp.instance, () => fakeClient);
  });

  setUp(() => SharedPreferences.setMockInitialValues({'mirror_token': 'tok'}));

  for (final scale in [1.0, 2.0]) {
    for (final lang in ['en', 'zh']) {
      final s = lookupS(Locale(lang));
      final labels = [s.fabWorkout, s.fabDiet, s.fabSleep, s.fabHealth, s.fabSupplement];

      for (final right in [115.0, 24.0]) {
        testWidgets('every button stays on the screen and the fan keeps its shape '
            '($lang, font scale $scale, + button ${right.toInt()} dp from the right)',
            (tester) async {
          await openFan(tester, lang, scale, right: right);
          expect(tester.takeException(), isNull);
          final fab = tester.getCenter(find.byType(HomeFABButton));
          double? shift;
          for (var i = 0; i < labels.length; i++) {
            final button = tester.getRect(fanButton(labels[i]));
            expect(button.left, greaterThanOrEqualTo(_margin - 0.5), reason: labels[i]);
            expect(button.right, lessThanOrEqualTo(_screenWidth - _margin + 0.5),
                reason: labels[i]);
            // Each circle sits on the fan, moved sideways by the same amount as the others.
            final rad = _angles[i] * math.pi / 180;
            final circle = tester.getCenter(fanCircle(labels[i]));
            expect(circle.dy, closeTo(fab.dy - math.cos(rad) * _radius, 0.5), reason: labels[i]);
            final dx = circle.dx - (fab.dx + math.sin(rad) * _radius);
            shift ??= dx;
            expect(dx, closeTo(shift, 0.5), reason: labels[i]);
          }
        });
      }

      testWidgets('each button opens its sheet ($lang, font scale $scale)', (tester) async {
        final sheets = [WorkoutLogSheet, DietLogSheet, SleepLogSheet, HealthLogSheet,
            SupplementLogSheet];
        for (var i = 0; i < labels.length; i++) {
          await openFan(tester, lang, scale);
          await tester.tapAt(tester.getCenter(fanCircle(labels[i])));
          await tester.pumpAndSettle(const Duration(milliseconds: 100));
          expect(find.byType(sheets[i]), findsOneWidget, reason: labels[i]);
        }
      });
    }
  }
}
