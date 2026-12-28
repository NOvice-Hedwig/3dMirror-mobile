// Release builds merge only android/app/src/main/AndroidManifest.xml: the INTERNET
// permission in the debug and profile manifests doesn't reach them, and without it a
// release app can't call the API.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the main Android manifest asks for INTERNET', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(
      RegExp(r'<uses-permission\s+android:name="android\.permission\.INTERNET"\s*/>')
          .hasMatch(manifest),
      isTrue,
    );
  });

  // The token lives in flutter_secure_storage (Android Keystore). A backup restored on
  // another device can't be decrypted there, and the app keeps nothing else worth backing up.
  test('the app opts out of Android backup', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final application = RegExp(r'<application\b[^>]*>').firstMatch(manifest)!.group(0)!;
    expect(application, contains('android:allowBackup="false"'));
  });
}
