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
    expect(kApiBaseUrlDefined, isFalse);
  });

  group('releaseApiProblem', () {
    String? problem(String url, {bool defined = true}) =>
        releaseApiProblem(defined: defined, url: url);

    test('accepts an https URL with a host', () {
      expect(problem('https://api.example.com'), isNull);
      expect(problem('https://api.example.com:8443/v1'), isNull);
      expect(problem('HTTPS://api.example.com'), isNull);
    });

    test('refuses a build that did not set it, even with an https default', () {
      expect(problem('https://api.example.com', defined: false), contains('not set'));
    });

    test('refuses http, other schemes, no host and garbage', () {
      for (final url in ['http://api.example.com', 'http://10.0.2.2:8000', 'ftp://x.com',
                         'https://', 'https:///path', 'api.example.com', '', '::']) {
        expect(problem(url), contains('https'), reason: url);
      }
    });
  });

  test('checkReleaseApiConfig does nothing outside release builds', () {
    expect(checkReleaseApiConfig, returnsNormally);
  });
}
