import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Deletes the copies of body photos that image_picker leaves on the phone.
///
/// The photo step uploads its photos and then has no use for the local files, which are
/// sensitive personal information.
/// - Android: the camera writes `<uuid><digits>.jpg` to the app's cache folder; with
///   imageQuality below 100 the plugin writes a `scaled_` copy and deletes that original.
///   A capture cancelled in the camera app leaves the empty original, and the app never
///   gets its path, so the cache folder is searched for both names.
/// - iOS: the file returned is the only copy.
class PickedPhotos {
  PickedPhotos(this._cacheFolder);

  /// The folder image_picker's camera files go to, or null where there is none to search.
  final Future<Directory?> Function() _cacheFolder;

  /// File names the Android camera path of image_picker gives (UUIDs are lowercase).
  static final cameraFileName = RegExp(
      r'^(scaled_)?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\d+\.jpg$');

  /// Deletes [files] only. Never throws: a file that is already gone or can't be deleted
  /// is skipped.
  Future<void> delete(Iterable<File> files) async {
    for (final file in files.toList()) {
      await _delete(file);
    }
  }

  /// Deletes [files] and every camera file in the cache folder, so only when no photo
  /// there is still needed. Never throws, like [delete].
  Future<void> deleteAll(Iterable<File> files) async {
    await delete(files);
    final Directory? folder;
    try {
      folder = await _cacheFolder();
    } catch (_) {
      return;
    }
    if (folder == null || !await folder.exists()) return;
    try {
      await for (final entry in folder.list(followLinks: false)) {
        final name = entry.uri.pathSegments.last;
        if (entry is File && cameraFileName.hasMatch(name)) await _delete(entry);
      }
    } on FileSystemException {
      // The folder changed or became unreadable while listing: nothing more to do.
    }
  }

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // Already gone, or not deletable.
    }
  }
}

final pickedPhotosProvider = Provider<PickedPhotos>((ref) => PickedPhotos(
    () async => Platform.isAndroid ? await getTemporaryDirectory() : null));
