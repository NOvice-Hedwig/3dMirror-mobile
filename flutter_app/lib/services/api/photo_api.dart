import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'session_store.dart';

import '../../models/body_photo.dart';
import 'api_http.dart';
import '../../core/config/api_config.dart';

/// A failed photo request. Not shown to users (screens show their own translated text),
/// so the message is a technical English description.
class PhotoException implements Exception {
  final String message;
  final int? status;
  const PhotoException(this.message, [this.status]);
  @override String toString() =>
      status == null ? 'PhotoException: $message' : 'PhotoException($status): $message';
}

/// The upload sent nothing and got no answer for [PhotoApi.uploadIdleTimeout]; the request
/// was cancelled.
class PhotoUploadTimeout extends PhotoException {
  const PhotoUploadTimeout() : super('upload timed out');
}

class PhotoApi {
  PhotoApi._();
  static final PhotoApi instance = PhotoApi._();

  static const defaultUploadIdleTimeout = Duration(seconds: 30);

  /// How long an upload may go without sending any bytes and without an answer before it
  /// fails with [PhotoUploadTimeout]. Counted from the last bytes sent, not from the start:
  /// photos can be up to 10 MB each (the backend's limit), so a slow upload that keeps
  /// sending isn't cut off, while one that can't connect or gets no answer fails.
  @visibleForTesting
  static Duration uploadIdleTimeout = defaultUploadIdleTimeout;

  static const _base = kApiBaseUrl;

  // ── Upload ─────────────────────────────────────────────────────────────────

  /// Throws [PhotoUploadTimeout] when stalled (see [uploadIdleTimeout]), [PhotoException]
  /// on an error status.
  Future<List<String>> uploadPhotos(Map<PhotoAngle, File> photos) async {
    final token = await _token();
    final abort = Completer<void>();
    final timedOut = Completer<Never>();
    Timer? idle;
    void stillMoving() {
      idle?.cancel();
      idle = Timer(uploadIdleTimeout, () {
        if (!abort.isCompleted) abort.complete();
        if (!timedOut.isCompleted) timedOut.completeError(const PhotoUploadTimeout());
      });
    }

    final request = _UploadRequest(Uri.parse('$_base/photos/upload'),
        abortTrigger: abort.future, onBytesSent: stillMoving)
      ..headers['Authorization'] = 'Bearer $token';

    for (final entry in photos.entries) {
      final angle = entry.key.apiValue;
      final file  = entry.value;
      request.files.add(await http.MultipartFile.fromPath(
        angle, file.path,
        filename: '$angle.jpg',
        contentType: MediaType('image', 'jpeg'),
      ));
    }

    Future<String> sendAndRead() async {
      final streamed = await ApiHttp.instance.send(request);
      final body     = await streamed.stream.bytesToString();
      if (streamed.statusCode != 200 && streamed.statusCode != 201) {
        throw PhotoException('upload failed', streamed.statusCode);
      }
      return body;
    }

    final String body;
    stillMoving();
    try {
      // The client may not stop on abort (it isn't required to), so the timeout wins the race.
      body = await Future.any([sendAndRead(), timedOut.future]);
    } on http.RequestAbortedException {
      throw const PhotoUploadTimeout();
    } finally {
      idle?.cancel();
    }

    final decoded = json.decode(body) as Map<String, dynamic>;
    return (decoded['photo_ids'] as List<dynamic>)
        .map((e) => e as String)
        .toList();
  }

  // ── Analyze ────────────────────────────────────────────────────────────────

  /// Runs the analysis and returns the stored record. A failed, unavailable or disabled
  /// analysis is still a record (HTTP 200, check [BodyAnalysis.status]); throws only on
  /// transport errors.
  Future<BodyAnalysis> analyzePhotos(List<String> photoIds) async {
    final token = await _token();
    // Form-encoded, repeated field: matches FastAPI's `photo_ids: list[str] = Form(...)`.
    final formBody = photoIds.map((id) => 'photo_ids=${Uri.encodeComponent(id)}').join('&');
    final r = await ApiHttp.instance.post(
      Uri.parse('$_base/photos/analyze'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: formBody,
    );
    if (r.statusCode != 200) throw PhotoException('analysis request failed', r.statusCode);
    return BodyAnalysis.fromJson(json.decode(r.body) as Map<String, dynamic>);
  }

  /// The user's most recent analysis, or null if there is none.
  /// [okOnly] returns the most recent one with values (status ok).
  Future<BodyAnalysis?> fetchLatestAnalysis({bool okOnly = false}) async {
    final token = await _token();
    final uri = Uri.parse('$_base/photos/analysis/latest')
        .replace(queryParameters: okOnly ? {'status': 'ok'} : null);
    final r = await ApiHttp.instance.get(uri, headers: {'Authorization': 'Bearer $token'});
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw PhotoException('fetching the latest analysis failed', r.statusCode);
    return BodyAnalysis.fromJson(json.decode(r.body) as Map<String, dynamic>);
  }

  // ── List ───────────────────────────────────────────────────────────────────

  Future<List<BodyPhoto>> listPhotos({String? sessionId}) async {
    final token = await _token();
    final uri   = Uri.parse('$_base/photos').replace(
        queryParameters: sessionId != null ? {'session_id': sessionId} : null);
    final r = await ApiHttp.instance.get(uri,
        headers: {'Authorization': 'Bearer $token'});
    if (r.statusCode != 200) throw PhotoException('listing photos failed', r.statusCode);
    final decoded = json.decode(r.body) as Map<String, dynamic>;
    return (decoded['photos'] as List<dynamic>)
        .map((e) => BodyPhoto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ── helpers ────────────────────────────────────────────────────────────────

  Future<String> _token() async {
    final t = await SessionStore.token();
    if (t == null) throw const PhotoException('not signed in');
    return t;
  }
}

/// A multipart upload that can be cancelled and calls [onBytesSent] for each part of the
/// body the client reads, i.e. as it is sent.
class _UploadRequest extends http.MultipartRequest with http.Abortable {
  _UploadRequest(Uri url, {required this.abortTrigger, required this.onBytesSent})
      : super('POST', url);

  @override
  final Future<void>? abortTrigger;
  final void Function() onBytesSent;

  @override
  http.ByteStream finalize() => http.ByteStream(super.finalize().map((chunk) {
        onBytesSent();
        return chunk;
      }));
}
