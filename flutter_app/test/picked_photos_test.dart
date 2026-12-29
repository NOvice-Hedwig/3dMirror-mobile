import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_3d/services/picked_photos.dart';

/// Names the Android camera path of image_picker gives its files: File.createTempFile with
/// a random UUID prefix (the original), and `scaled_` + that name (the copy at
/// imageQuality < 100).
const _original = '1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.jpg';
const _scaled   = 'scaled_1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.jpg';
const _cancelled = '9f0c1d2e-3a4b-4c5d-8e6f-7a8b9c0d1e2f42.jpg';   // left by a cancelled capture

void main() {
  late Directory cache;
  setUp(() => cache = Directory.systemTemp.createTempSync('picked_photos_test'));
  tearDown(() => cache.deleteSync(recursive: true));

  File put(String name) => File('${cache.path}/$name')..writeAsBytesSync([0xFF, 0xD8, 0xFF]);
  List<String> left() => cache.listSync().map((e) => e.uri.pathSegments.lastWhere((s) => s.isNotEmpty)).toList()..sort();

  group('PickedPhotos.deleteAll', () {
    test('deletes the files it is given, wherever they are', () async {
      final elsewhere = Directory.systemTemp.createTempSync('picked_elsewhere');
      addTearDown(() => elsewhere.deleteSync(recursive: true));
      final ios = File('${elsewhere.path}/image_picker_ABC.jpg')..writeAsBytesSync([1]);
      await PickedPhotos(() async => null).deleteAll([ios]);
      expect(ios.existsSync(), isFalse);
    });

    test('with a cache folder, also deletes every camera file left in it', () async {
      final given = put(_scaled);
      put(_original);
      put(_cancelled);
      await PickedPhotos(() async => cache).deleteAll([given]);
      expect(left(), isEmpty);
    });

    test('leaves other files and folders in the cache folder', () async {
      put(_scaled);
      put('notes.jpg');
      put('scaled_holiday.jpg');                                     // not a camera name
      put('1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.png');     // not .jpg
      put('x1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.jpg');    // prefix before the uuid
      Directory('${cache.path}/1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.jpg').createSync();
      await PickedPhotos(() async => cache).deleteAll(const []);
      expect(left(), [
        '1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.jpg',   // the folder
        '1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.png',
        'notes.jpg',
        'scaled_holiday.jpg',
        'x1b4e28ba-2fa1-11d2-883f-0016d3cca427123456789.jpg',
      ]);
    });

    test('a file that is already gone, a missing cache folder or a failing lookup is not an error',
        () async {
      final gone = File('${cache.path}/$_scaled');
      await PickedPhotos(() async => cache).deleteAll([gone, gone]);
      await PickedPhotos(() async => Directory('${cache.path}/missing')).deleteAll([gone]);
      await PickedPhotos(() async => throw const FileSystemException('no cache dir'))
          .deleteAll([put(_scaled)]);
      expect(left(), isEmpty);   // the given file is still deleted
    });
  });

  group('PickedPhotos.delete', () {
    test('deletes only the files it is given, not other camera files', () async {
      final given = put(_scaled);
      put(_cancelled);
      await PickedPhotos(() async => cache).delete([given, given]);   // the second is gone
      expect(left(), [_cancelled]);
    });
  });

  test('the camera file pattern', () {
    for (final name in [_original, _scaled, _cancelled]) {
      expect(PickedPhotos.cameraFileName.hasMatch(name), isTrue, reason: name);
    }
    for (final name in ['notes.jpg', 'scaled_.jpg', '$_original.tmp', 'scaled_scaled_$_original',
                        '1B4E28BA-2FA1-11D2-883F-0016D3CCA427123.jpg']) {
      expect(PickedPhotos.cameraFileName.hasMatch(name), isFalse, reason: name);
    }
  });
}
