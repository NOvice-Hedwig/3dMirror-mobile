// Smoke test: the real app root (AppSession and MirrorApp: router, theme, localizations, session
// listener) starts and, with no stored session, shows the login screen.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_3d/main.dart';
import 'package:mirror_3d/providers/locale_provider.dart';

import 'support/fake_session.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester, AppLanguage language) async {
    await tester.pumpWidget(AppSession(initialLanguage: language));
    // Router redirect (async prefs read) and the entrance animations.
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('signed out: the app opens on the login screen, in Chinese by default',
      (tester) async {
    seedSession();
    tester.platformDispatcher.localesTestValue = const [Locale('zh', 'CN')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester, AppLanguage.system);

    expect(find.text('发送验证码'), findsOneWidget);        // send-code button
    expect(find.text('手机号'), findsWidgets);              // phone tab and placeholder
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed out with English chosen: the login screen is in English',
      (tester) async {
    seedSession(prefs: {'locale': 'en'});

    await pumpApp(tester, AppLanguage.en);

    expect(find.text('Send code'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
