import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/core/theme/app_theme.dart';
import 'package:mirror_3d/features/onboarding/photo_capture_screen.dart';
import 'package:mirror_3d/providers/profile_provider.dart';
import 'package:mirror_3d/services/api/api_http.dart';
import 'package:mirror_3d/services/api/profile_api.dart';
import 'package:mirror_3d/services/picked_photos.dart';

import 'support/fake_session.dart';

/// The photo step deletes image_picker's local copies of the photos: right after a
/// successful upload, and whenever the user leaves the screen (Later, Back, finishing).

// A 1x1 PNG, so the photo cards can decode the fake camera's files.
final _image = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');

late Directory cache;   // stands in for the app's cache folder
var picks = 0;
var uploadStatus = 200;
var onboardingStatus = 200;
final uploads = <http.BaseRequest>[];
Completer<void>? uploadGate;   // when set, the upload waits for it

/// What the Android camera path of image_picker returns: a scaled copy in the cache folder.
File fakeCameraShot() {
  picks++;
  return File('${cache.path}/scaled_0000000$picks-2fa1-11d2-883f-0016d3cca427${picks}1.jpg')
    ..writeAsBytesSync(_image);
}

List<String> cacheFiles() => cache.listSync().map((e) => e.path).toList();

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(json.encode(body)), status,
        headers: {'content-type': 'application/json'});

Future<GoRouter> pumpPhotoStep(WidgetTester tester, {String lang = 'en'}) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(initialLocation: '/', routes: [
    GoRoute(path: '/', builder: (_, __) => const Scaffold(body: Text('home'))),
    GoRoute(path: '/photo', builder: (_, __) => const PhotoCaptureScreen()),
  ]);
  final folder = cache;
  final profileApi = ProfileApi(MockClient((r) async => jsonResponse(
      onboardingStatus == 200
          ? {'id': 'u1', 'phone': '+8613800138001', 'email': null, 'onboarded': true}
          : {'code': 'profile_incomplete', 'detail': '…'},
      onboardingStatus)));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      profileApiProvider.overrideWithValue(profileApi),
      // This test's folder, even if the screen is closed after the test.
      pickedPhotosProvider.overrideWithValue(PickedPhotos(() async => folder)),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: MirrorTheme.light,
      locale: Locale(lang),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    ),
  ));
  await tester.pumpAndSettle();
  router.push('/photo');   // as home's left swipe does
  await tester.pumpAndSettle();
  return router;
}

Future<void> takePhotos(WidgetTester tester, List<String> angles) async {
  for (final angle in angles) {
    await tester.tap(find.text(angle));
    await tester.pumpAndSettle();
  }
}

/// Lets real file and network work finish (it doesn't run on the test's fake clock),
/// pumping frames [step] apart on the test clock, until [done] or 200 rounds have passed.
/// Then settles the animations, unless one runs until later ([andSettle] false, e.g. the
/// upload spinner).
Future<void> settle(WidgetTester tester, bool Function() done,
    {bool andSettle = true, Duration step = const Duration(milliseconds: 50)}) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(step);
  }
  if (andSettle) await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    // ApiHttp.instance is created on first use; create it inside the fake-client zone.
    http.runWithClient(() => ApiHttp.instance, () => MockClient((r) async {
      if (r.url.path == '/photos/upload') {
        uploads.add(r);
        await uploadGate?.future;
        return uploadStatus == 200
            ? jsonResponse({'photo_ids': ['p1', 'p2', 'p3']})
            : jsonResponse({'detail': 'nope'}, uploadStatus);
      }
      return jsonResponse({'detail': 'not faked'}, 500);   // background analysis: ignored
    }));
  });

  setUp(() {
    seedSession(token: 't', userId: 'u1');
    cache = Directory.systemTemp.createTempSync('photo_step_cache');
    picks = 0;
    uploadStatus = 200;
    onboardingStatus = 200;
    uploads.clear();
    uploadGate = null;
    // flutter_timezone's platform side (ApiHttp's X-Timezone header), faked.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter_timezone'),
        (call) async => call.method == 'getLocalTimezone' ? 'Asia/Shanghai' : null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/image_picker'),
        (call) async => call.method == 'pickImage' ? fakeCameraShot().path : null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/image_picker'), null);
    try {
      cache.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows: a photo still shown may be open in the image decoder. It's a temp folder.
    }
  });

  testWidgets('after a successful upload no copies are left, including a cancelled capture',
      (tester) async {
    // The empty original a capture cancelled in the camera app leaves behind.
    File('${cache.path}/0000000c-2fa1-11d2-883f-0016d3cca42742.jpg').writeAsBytesSync([]);
    await pumpPhotoStep(tester);
    await takePhotos(tester, ['Front', 'Side', 'Back']);
    expect(cacheFiles(), hasLength(4));

    await tester.tap(find.text('Upload and finish'));
    await settle(tester, () => find.text('home').evaluate().isNotEmpty && cacheFiles().isEmpty);

    expect(uploads, hasLength(1));
    expect(find.text('home'), findsOneWidget);
    expect(cacheFiles(), isEmpty);
  });

  testWidgets('the copies are deleted right after the upload, even if finishing then fails',
      (tester) async {
    onboardingStatus = 400;
    await pumpPhotoStep(tester);
    await takePhotos(tester, ['Front']);

    await tester.tap(find.text('Skip the rest and finish'));
    await settle(tester, () => find.text('Please complete your profile first').evaluate().isNotEmpty);

    expect(uploads, hasLength(1));
    expect(find.byType(PhotoCaptureScreen), findsOneWidget);   // still on the step
    expect(cacheFiles(), isEmpty);
    expect(find.text('0 / 3 done'), findsOneWidget);   // the deleted files aren't shown
  });

  testWidgets('a photo taken during the upload is kept, and shown', (tester) async {
    onboardingStatus = 400;   // so the step stays open afterwards
    uploadGate = Completer<void>();
    await pumpPhotoStep(tester);
    await takePhotos(tester, ['Front']);

    await tester.tap(find.text('Skip the rest and finish'));
    await settle(tester, () => uploads.isNotEmpty, andSettle: false);   // the spinner runs
    await tester.tap(find.text('Side'));
    await tester.pump();
    expect(cacheFiles(), hasLength(2));

    uploadGate!.complete();
    await settle(tester, () => find.text('Please complete your profile first').evaluate().isNotEmpty);
    expect(cacheFiles(), [endsWith('scaled_00000002-2fa1-11d2-883f-0016d3cca42721.jpg')]);
    expect(find.text('1 / 3 done'), findsOneWidget);
  });

  testWidgets('an upload that gets no answer times out with a retry; the photos stay until '
      'it succeeds', (tester) async {
    uploadGate = Completer<void>();   // the server never answers
    await pumpPhotoStep(tester);
    await takePhotos(tester, ['Front', 'Side', 'Back']);

    await tester.tap(find.text('Upload and finish'));
    await settle(tester, () => find.text('Retry').evaluate().isNotEmpty,
        step: const Duration(seconds: 1));   // the test clock runs a second per round
    expect(find.text('The upload took too long. Check your connection and try again.'),
        findsOneWidget);
    expect(cacheFiles(), hasLength(3));   // kept for the retry
    expect(find.text('Upload and finish'), findsOneWidget);   // no longer uploading

    uploadGate = null;   // the server answers again
    await tester.tap(find.text('Retry'));
    await settle(tester, () => find.text('home').evaluate().isNotEmpty && cacheFiles().isEmpty);
    expect(uploads, hasLength(2));
    expect(find.text('home'), findsOneWidget);
    expect(cacheFiles(), isEmpty);
  });

  testWidgets('in Chinese the timeout reads 上传超时 with 重试', (tester) async {
    uploadGate = Completer<void>();
    await pumpPhotoStep(tester, lang: 'zh');
    await takePhotos(tester, ['前视图']);

    await tester.tap(find.text('跳过剩余并完成'));
    await settle(tester, () => find.text('重试').evaluate().isNotEmpty,
        step: const Duration(seconds: 1));
    expect(find.text('上传超时，请检查网络连接后重试。'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });

  testWidgets('after a timeout, leaving deletes the photos', (tester) async {
    uploadGate = Completer<void>();
    final router = await pumpPhotoStep(tester);
    await takePhotos(tester, ['Front']);

    await tester.tap(find.text('Skip the rest and finish'));
    await settle(tester, () => find.text('Retry').evaluate().isNotEmpty,
        step: const Duration(seconds: 1));
    expect(cacheFiles(), hasLength(1));

    router.pop();
    await settle(tester, () => cacheFiles().isEmpty);
    expect(find.text('home'), findsOneWidget);
    expect(cacheFiles(), isEmpty);
  });

  testWidgets('a failed upload keeps the photos for a retry; Back then deletes them',
      (tester) async {
    uploadStatus = 500;
    final router = await pumpPhotoStep(tester);
    await takePhotos(tester, ['Front', 'Side']);

    await tester.tap(find.text('Skip the rest and finish'));
    await settle(tester, () => find.textContaining('Upload failed').evaluate().isNotEmpty);
    expect(cacheFiles(), hasLength(2));
    expect(find.text('2 / 3 done'), findsOneWidget);

    router.pop();
    await settle(tester, () => cacheFiles().isEmpty);
    expect(find.text('home'), findsOneWidget);
    expect(cacheFiles(), isEmpty);
  });

  testWidgets('Later deletes the photos taken so far', (tester) async {
    await pumpPhotoStep(tester);
    await takePhotos(tester, ['Front']);

    await tester.tap(find.text('Later'));
    await settle(tester, () => find.text('home').evaluate().isNotEmpty && cacheFiles().isEmpty);

    expect(uploads, isEmpty);
    expect(find.text('home'), findsOneWidget);
    expect(cacheFiles(), isEmpty);
  });
}
