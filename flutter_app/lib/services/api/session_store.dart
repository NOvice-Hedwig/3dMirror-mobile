import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The signed-in session: the token and its user id, in the platform's secure storage
/// (Android Keystore, iOS Keychain), always written and cleared together. Keeping them
/// together matters on iOS, where Keychain items survive an uninstall but
/// SharedPreferences don't.
///
/// Since 2026-12-28. Sessions saved by older builds (in SharedPreferences) are not read:
/// those users sign in once more.
class SessionStore {
  SessionStore._();

  static const tokenKey = 'mirror_token';
  static const userIdKey = 'mirror_user_id';
  static const _storage = FlutterSecureStorage();

  static Future<String?> token() => _storage.read(key: tokenKey);
  static Future<String?> userId() => _storage.read(key: userIdKey);

  static Future<void> save({required String token, required String userId}) async {
    await _storage.write(key: userIdKey, value: userId);
    await _storage.write(key: tokenKey, value: token);
  }

  static Future<void> clear() async {
    await _storage.delete(key: tokenKey);
    await _storage.delete(key: userIdKey);
  }
}
