import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/core/theme/app_theme.dart';
import 'package:mirror_3d/features/me/account_mask.dart';
import 'package:mirror_3d/features/me/me_screen.dart';
import 'package:mirror_3d/providers/profile_provider.dart';
import 'package:mirror_3d/services/api/profile_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A backend holding one profile: GET returns it, PATCH merges the body into it
/// (trimming display_name like the server), unless [patchError] is set.
class FakeProfileBackend {
  FakeProfileBackend(this.profile);
  Map<String, dynamic> profile;
  http.Response? patchError;
  final patches = <Map<String, dynamic>>[];

  ProfileApi get api => ProfileApi(MockClient((r) async {
    if (r.method == 'PATCH') {
      final body = json.decode(r.body) as Map<String, dynamic>;
      patches.add(body);
      if (patchError != null) return patchError!;
      profile = {...profile, ...body};
      if (body.containsKey('display_name')) {
        final name = (body['display_name'] as String?)?.trim();
        profile['display_name'] = (name?.isEmpty ?? true) ? null : name;
      }
    }
    return _json(profile);
  }));
}

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(json.encode(body)), status, headers: {'content-type': 'application/json'});

Map<String, dynamic> profile({String? name, String? phone = '+8613800138001', String? email,
    String? gender = 'female', double? heightCm = 165}) => {
  'id': 'u1', 'phone': phone, 'email': email, 'display_name': name, 'onboarded': true,
  'gender': gender, 'height_cm': heightCm,
};

Future<void> pumpMe(WidgetTester tester, FakeProfileBackend backend, String lang) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [profileApiProvider.overrideWithValue(backend.api)],
    child: MaterialApp(
      // The app's theme: its full-width button minimum broke the sheet on the device.
      theme: MirrorTheme.light,
      locale: Locale(lang),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const MeScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({'mirror_token': 't', 'mirror_user_id': 'u1'}));

  group('maskAccountId', () {
    test('phone: country code, first 3 and last 2 of the national number', () {
      expect(maskAccountId('+8613800138001'), '+86 138 ****** 01');
      expect(maskAccountId('+12025550123'), '+1 202 ***** 23');
      expect(maskAccountId('+447911123456'), '+44 791 ***** 56');
    });

    test('a short national number keeps only its last 2 digits', () {
      expect(maskAccountId('+8612345'), '+86 *** 45');
    });

    test('a value that is not a phone number hides every digit but the last 2', () {
      expect(maskAccountId('8613800138001'), '*********** 01');   // legacy row without "+"
    });

    test('email: first 2 characters of the local part', () {
      expect(maskAccountId('ada.lovelace@example.com'), 'ad****@example.com');
      expect(maskAccountId('ab@example.com'), 'ab@example.com');
    });

    test('nothing to show', () {
      expect(maskAccountId(null), '—');
      expect(maskAccountId(''), '—');
      expect(maskAccountId('  '), '—');
    });
  });

  group('Me header', () {
    testWidgets('shows the nickname and the masked number', (tester) async {
      await pumpMe(tester, FakeProfileBackend(profile(name: 'Ada')), 'en');
      expect(find.text('Ada'), findsOneWidget);
      expect(find.text('+86 138 ****** 01'), findsOneWidget);
      expect(find.text('3D Mirror user'), findsNothing);
    });

    testWidgets('without a nickname shows the default name, in both languages', (tester) async {
      await pumpMe(tester, FakeProfileBackend(profile()), 'en');
      expect(find.text('3D Mirror user'), findsOneWidget);
      await pumpMe(tester, FakeProfileBackend(profile(phone: null, email: 'ada@example.com')), 'zh');
      expect(find.text('3D Mirror 用户'), findsOneWidget);
      expect(find.text('ad****@example.com'), findsOneWidget);
    });

    testWidgets('a long nickname stays on one line', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      await pumpMe(tester, FakeProfileBackend(profile(name: 'W' * 30)), 'en');
      final text = tester.widget<Text>(find.text('W' * 30));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    testWidgets('edit the nickname, then clear it back to the default', (tester) async {
      final backend = FakeProfileBackend(profile(name: 'Ada'));
      await pumpMe(tester, backend, 'en');

      await tester.tap(find.byKey(const ValueKey('me-header')));
      await tester.pumpAndSettle();
      expect(find.text('Nickname'), findsOneWidget);
      expect(find.text('Leave empty to show the default name'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  Ada L  ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(backend.patches.last, {'display_name': '  Ada L  '});
      expect(find.text('Ada L'), findsOneWidget);
      expect(find.text('Save'), findsNothing);   // sheet closed

      await tester.tap(find.byKey(const ValueKey('me-header')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(backend.patches.last, {'display_name': ''});
      expect(find.text('3D Mirror user'), findsOneWidget);
    });

    testWidgets('a failed save keeps the sheet open with the reason (Chinese)', (tester) async {
      final backend = FakeProfileBackend(profile(name: 'Ada'))
        ..patchError = http.Response('offline', 503);
      await pumpMe(tester, backend, 'zh');
      await tester.tap(find.byKey(const ValueKey('me-header')));
      await tester.pumpAndSettle();
      expect(find.text('昵称'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Bea');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('保存'), findsOneWidget);                // still open
      expect(find.textContaining('503'), findsOneWidget);       // errorNetworkStatus
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('Ada'), findsOneWidget);
    });
  });

  group('Me profile row (gender and height)', () {
    testWidgets('shows gender and height, in both languages', (tester) async {
      await pumpMe(tester, FakeProfileBackend(profile()), 'en');
      expect(find.text('PROFILE'), findsOneWidget);
      expect(find.text('Female · 165 cm'), findsOneWidget);
      await pumpMe(tester, FakeProfileBackend(profile(gender: 'male', heightCm: 172.5)), 'zh');
      expect(find.text('男 · 172.5 cm'), findsOneWidget);
    });

    testWidgets('change gender and height, saved with PATCH /users/me', (tester) async {
      final backend = FakeProfileBackend(profile(name: 'Ada'));
      await pumpMe(tester, backend, 'en');
      await tester.tap(find.text('PROFILE'));
      await tester.pumpAndSettle();
      expect(find.text('Gender and height'), findsOneWidget);
      expect(find.text('Height (cm)'), findsOneWidget);
      await tester.tap(find.text('Male'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CupertinoPicker), const Offset(0, -80));   // two steps up
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(backend.patches.single, {'gender': 'male', 'height_cm': 166.0});
      expect(find.text('Male · 166 cm'), findsOneWidget);
      expect(find.text('Ada'), findsOneWidget);           // the nickname is untouched
      expect(find.text('Save'), findsNothing);            // sheet closed
    });

    testWidgets('saving without changes sends the current values; cancel sends nothing',
        (tester) async {
      final backend = FakeProfileBackend(profile(heightCm: 241));   // outside the wheel
      await pumpMe(tester, backend, 'en');
      await tester.tap(find.text('PROFILE'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(backend.patches, isEmpty);
      await tester.tap(find.text('PROFILE'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(backend.patches.single, {'gender': 'female', 'height_cm': 241.0});
    });

    testWidgets('a failed save keeps the sheet open with the reason (Chinese)', (tester) async {
      final backend = FakeProfileBackend(profile())
        ..patchError = http.Response('offline', 503);
      await pumpMe(tester, backend, 'zh');
      await tester.tap(find.text('PROFILE'));
      await tester.pumpAndSettle();
      expect(find.text('性别和身高'), findsOneWidget);
      await tester.tap(find.text('男'));
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('保存'), findsOneWidget);
      expect(find.textContaining('503'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('女 · 165 cm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
