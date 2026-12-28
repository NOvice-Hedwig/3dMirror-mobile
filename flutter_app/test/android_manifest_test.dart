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
}
