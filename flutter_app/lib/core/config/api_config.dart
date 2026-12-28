import 'package:flutter/foundation.dart';

/// The backend's base URL, set at build time with `--dart-define=API_BASE_URL=...`.
///
/// Without it, builds use the Android emulator's address for a backend on the host
/// machine. Every API class reads this one constant.
const String kApiBaseUrl =
    String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000');

/// Whether the build set `API_BASE_URL` at all.
const bool kApiBaseUrlDefined = bool.hasEnvironment('API_BASE_URL');

/// Why [url] can't be a release build's API address, or null if it can: release builds
/// must set it, to an https URL with a host. `android/app/build.gradle.kts` applies the
/// same rule when building.
String? releaseApiProblem({required bool defined, required String url}) {
  if (!defined) {
    return 'API_BASE_URL is not set: build with --dart-define=API_BASE_URL=https://...';
  }
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return 'API_BASE_URL must be an https URL with a host, got "$url"';
  }
  return null;
}

/// Refuses to start a release build without an https API address. The Android build
/// already refuses to build one; this also covers iOS. Called first in `main()`.
void checkReleaseApiConfig() {
  if (!kReleaseMode) return;
  final problem = releaseApiProblem(defined: kApiBaseUrlDefined, url: kApiBaseUrl);
  if (problem != null) throw StateError(problem);
}
