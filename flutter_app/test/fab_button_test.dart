// The Home + menu on a phone in both languages at font scale 1.0 and 2.0 (§8.2 #32), on a
// Pixel 8 (411 dp wide) and a narrow phone (360 dp): every button and its label stay within
// the screen margins, no label overlaps another button's circle or label, and each button
// opens its sheet.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/features/home/home_design.dart';
import 'package:mirror_3d/features/home/widgets/fab_button.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/diet_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/health_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/sleep_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/supplement_log_sheet.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/workout_log_sheet.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _dpr = 2.625;
const _margin = 8.0;

final fakeClient = MockClient((req) async => http.Response('{}', 200));

/// Pumps the + button where Home puts it (`right: 115, bottom: 88`, or [right]) and opens it.
Future<void> openFan(WidgetTester tester, String lang, double textScale,
    {double right = 115, double width = 411}) async {
  tester.view.physicalSize = Size(width * _dpr, 2400);
  tester.view.devicePixelRatio = _dpr;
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

/// A label's size with the fan's label style at [scale].
Size labelSize(String label, double scale) {
  final p = TextPainter(
    text: TextSpan(text: label, style: kBarlow(size: 9)),
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.linear(scale),
    maxLines: 1,
  )..layout();
  final size = p.size;
  p.dispose();
  return size;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    http.runWithClient(() => ApiHttp.instance, () => fakeClient);
  });

  setUp(() => SharedPreferences.setMockInitialValues({'mirror_token': 'tok'}));

  // The test font draws every glyph 1 em wide, about twice as wide as the app's Barlow, so
  // font scale 0.5 here is roughly the default size on a phone.
  for (final lang in ['en', 'zh']) {
    testWidgets('at the default text size the fan is unchanged: radius 110 around the + '
        'button, full-size labels ($lang)', (tester) async {
      final s = lookupS(Locale(lang));
      final labels = [s.fabWorkout, s.fabDiet, s.fabSleep, s.fabHealth, s.fabSupplement];
      await openFan(tester, lang, 0.5);
      final fab = tester.getCenter(find.byType(HomeFABButton));
      const angles = [-72.0, -36.0, 0.0, 36.0, 72.0];
      for (var i = 0; i < labels.length; i++) {
        final a = angles[i] * math.pi / 180;
        final circle = tester.getCenter(fanCircle(labels[i]));
        expect(circle.dx, closeTo(fab.dx + math.sin(a) * 110, 0.5), reason: labels[i]);
        expect(circle.dy, closeTo(fab.dy - math.cos(a) * 110, 0.5), reason: labels[i]);
        expect(tester.getSize(find.text(labels[i])).width,
            closeTo(labelSize(labels[i], 0.5).width, 0.5), reason: labels[i]);
      }
    });
  }

  for (final width in [411.0, 360.0]) {
    for (final lang in ['en', 'zh']) {
      testWidgets('with large text labels are never smaller than at font scale 1.0 '
          '($lang, font scale 2.0, $width dp wide)', (tester) async {
        final s = lookupS(Locale(lang));
        await openFan(tester, lang, 2.0, width: width);
        for (final label in [s.fabWorkout, s.fabDiet, s.fabSleep, s.fabHealth,
            s.fabSupplement]) {
          final size = tester.getSize(find.text(label));
          final normal = labelSize(label, 1.0);
          expect(size.width, greaterThanOrEqualTo(normal.width - 0.5), reason: label);
          expect(size.height, greaterThanOrEqualTo(normal.height - 0.5), reason: label);
        }
      });
    }
  }

  for (final scale in [1.0, 2.0]) {
    for (final lang in ['en', 'zh']) {
      final s = lookupS(Locale(lang));
      final labels = [s.fabWorkout, s.fabDiet, s.fabSleep, s.fabHealth, s.fabSupplement];

      for (final width in [411.0, 360.0]) {
        for (final right in [115.0, 24.0]) {
          testWidgets('buttons stay within the margins and no label overlaps another button '
              '($lang, font scale $scale, $width dp wide, + button ${right.toInt()} dp from '
              'the right)', (tester) async {
            await openFan(tester, lang, scale, right: right, width: width);
            expect(tester.takeException(), isNull);
            final circles = [for (final l in labels) tester.getRect(fanCircle(l))];
            final texts = [for (final l in labels) tester.getRect(find.text(l))];
            for (var i = 0; i < labels.length; i++) {
              for (final r in [circles[i], texts[i]]) {
                expect(r.left, greaterThanOrEqualTo(_margin - 0.5), reason: labels[i]);
                expect(r.right, lessThanOrEqualTo(width - _margin + 0.5), reason: labels[i]);
                expect(r.top, greaterThanOrEqualTo(0), reason: labels[i]);
              }
              for (var j = 0; j < labels.length; j++) {
                if (i == j) continue;
                expect(texts[i].overlaps(circles[j]), isFalse,
                    reason: '${labels[i]} label overlaps the ${labels[j]} circle');
                expect(texts[i].overlaps(texts[j]), isFalse,
                    reason: '${labels[i]} label overlaps the ${labels[j]} label');
              }
            }
          });
        }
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
