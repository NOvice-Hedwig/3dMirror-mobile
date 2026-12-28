// print/debugPrint output reaches the device log in release builds too, and API responses
// hold personal data (body measurements, phone, email).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no print or debugPrint in lib/', () {
    final call = RegExp(r'\b(print|debugPrint)\(');
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first;
        if (call.hasMatch(code)) found.add('${f.path}:${i + 1}');
      }
    }
    expect(found, isEmpty);
  });
}
