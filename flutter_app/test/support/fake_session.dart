import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mirror_3d/services/api/session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seeds the device the way the app stores a session: the token and user id in secure
/// storage (SessionStore), everything else in SharedPreferences. With no token, the app
/// starts signed out.
void seedSession({String? token, String? userId, Map<String, Object> prefs = const {}}) {
  FlutterSecureStorage.setMockInitialValues({
    if (token != null) SessionStore.tokenKey: token,
    if (userId != null) SessionStore.userIdKey: userId,
  });
  SharedPreferences.setMockInitialValues(prefs);
}
