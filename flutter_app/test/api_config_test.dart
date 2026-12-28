import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_3d/core/config/api_config.dart';

void main() {
  test('only core/config/api_config.dart reads API_BASE_URL', () {
    final readers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().contains("'API_BASE_URL'"))
        .map((f) => f.path.replaceAll(r'\', '/'))
        .toList();
    expect(readers, ['lib/core/config/api_config.dart']);
  });

  test('tests run with the emulator default', () {
    expect(kApiBaseUrl, 'http://10.0.2.2:8000');
  });
}
