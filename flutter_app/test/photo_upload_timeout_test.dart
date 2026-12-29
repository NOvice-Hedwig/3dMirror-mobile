import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mirror_3d/models/body_photo.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:mirror_3d/services/api/photo_api.dart';

import 'support/fake_session.dart';

/// The photo upload fails with [PhotoUploadTimeout] when nothing is sent and no answer
/// arrives for [PhotoApi.uploadIdleTimeout], and cancels the request. It is measured from
/// the last bytes sent, so a slow upload that keeps sending is not cut off.

/// The server's behaviour for the next request.
late Future<http.StreamedResponse> Function(http.BaseRequest r) server;
http.BaseRequest? lastRequest;

class _FakeServer extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    lastRequest = request;
    return server(request);
  }
}

http.StreamedResponse ok() => http.StreamedResponse(
    Stream.value(utf8.encode(json.encode({'photo_ids': ['p1']}))), 200,
    headers: {'content-type': 'application/json'});

void main() {
  late Directory dir;
  late Map<PhotoAngle, File> photos;

  setUpAll(() {
    // ApiHttp.instance is created on first use; create it inside the fake-client zone.
    http.runWithClient(() => ApiHttp.instance, _FakeServer.new);
  });

  setUp(() {
    seedSession(token: 't', userId: 'u1');
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter_timezone'),
        (call) async => call.method == 'getLocalTimezone' ? 'Asia/Shanghai' : null);
    PhotoApi.uploadIdleTimeout = const Duration(milliseconds: 300);
    lastRequest = null;
    dir = Directory.systemTemp.createTempSync('photo_upload_timeout');
    photos = {
      for (final angle in PhotoAngle.values)
        angle: File('${dir.path}/${angle.apiValue}.jpg')..writeAsBytesSync(List.filled(64 * 1024, 7)),
    };
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('the default is 30 seconds without progress', () {
    expect(const Duration(seconds: 30), PhotoApi.defaultUploadIdleTimeout);
  });

  test('a server that never answers: PhotoUploadTimeout, and the request is cancelled',
      () async {
    server = (r) async {
      await r.finalize().drain<void>();   // the body is sent
      return Completer<http.StreamedResponse>().future;   // no answer
    };
    final started = DateTime.now();
    await expectLater(PhotoApi.instance.uploadPhotos(photos), throwsA(isA<PhotoUploadTimeout>()));
    expect(DateTime.now().difference(started), lessThan(const Duration(seconds: 3)));
    final abortTrigger = (lastRequest! as http.Abortable).abortTrigger!;
    await abortTrigger.timeout(const Duration(seconds: 1));   // completed: request cancelled
  });

  test('a connection that never opens (no bytes read) times out too', () async {
    server = (r) => Completer<http.StreamedResponse>().future;
    await expectLater(PhotoApi.instance.uploadPhotos(photos), throwsA(isA<PhotoUploadTimeout>()));
  });

  test('a slow upload that keeps sending is not cut off', () async {
    var chunks = 0;
    server = (r) async {
      await for (final _ in r.finalize()) {
        chunks++;
        await Future<void>.delayed(const Duration(milliseconds: 100));   // < the timeout
      }
      return ok();
    };
    final started = DateTime.now();
    expect(await PhotoApi.instance.uploadPhotos(photos), ['p1']);
    // Longer in total than the timeout, so only progress kept it alive.
    expect(DateTime.now().difference(started), greaterThan(const Duration(milliseconds: 600)));
    expect(chunks, greaterThan(6));
  });

  test('an answer that comes too long after the last bytes is a timeout', () async {
    server = (r) async {
      await r.finalize().drain<void>();
      await Future<void>.delayed(const Duration(milliseconds: 800));
      return ok();
    };
    await expectLater(PhotoApi.instance.uploadPhotos(photos), throwsA(isA<PhotoUploadTimeout>()));
  });

  test('other failures are unchanged: an error status is a PhotoException, not a timeout',
      () async {
    server = (r) async {
      await r.finalize().drain<void>();
      return http.StreamedResponse(Stream.value(utf8.encode('{}')), 500);
    };
    await expectLater(PhotoApi.instance.uploadPhotos(photos),
        throwsA(isA<PhotoException>().having((e) => e is PhotoUploadTimeout, 'timeout', isFalse)
            .having((e) => e.status, 'status', 500)));
  });
}
