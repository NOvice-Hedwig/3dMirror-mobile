// The session (token + user id) lives in secure storage, not SharedPreferences
// (since 2026-12-28). Sessions saved by older builds are not read: users sign in again.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_3d/main.dart';
import 'package:mirror_3d/providers/locale_provider.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:mirror_3d/services/api/auth_api.dart';
import 'package:mirror_3d/services/api/session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_session.dart';

void main() {
  setUp(seedSession);

  test('signing in stores the token and user id in secure storage only', () async {
    await AuthApi.instance.persistToken('tok-1', 'user-1');

    expect(await AuthApi.instance.getToken(), 'tok-1');
    expect(await AuthApi.instance.getUserId(), 'user-1');
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  test('signing out clears the token, the user id and the onboarded marker', () async {
    seedSession(token: 'tok-1', userId: 'user-1', prefs: {kOnboardedUserKey: 'user-1'});

    await AuthApi.instance.signOut();

    expect(await SessionStore.token(), isNull);
    expect(await SessionStore.userId(), isNull);
    expect((await SharedPreferences.getInstance()).getString(kOnboardedUserKey), isNull);
  });

  testWidgets('a session an older build left in SharedPreferences is not used: login shows',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'mirror_token': 'old-plain-token',
      'mirror_user_id': 'user-1',
      kOnboardedUserKey: 'user-1',
      'locale': 'en',
    });

    await tester.pumpWidget(const AppSession(initialLanguage: AppLanguage.en));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Send code'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a session in secure storage opens past the login screen', (tester) async {
    seedSession(token: 'tok-1', userId: 'user-1',
        prefs: {kOnboardedUserKey: 'user-1', 'locale': 'en'});

    await tester.pumpWidget(const AppSession(initialLanguage: AppLanguage.en));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Send code'), findsNothing);
  });
}
