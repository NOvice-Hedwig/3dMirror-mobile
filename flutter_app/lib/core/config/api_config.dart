/// The backend's base URL, set at build time with `--dart-define=API_BASE_URL=...`.
///
/// Without it, builds use the Android emulator's address for a backend on the host
/// machine. Every API class reads this one constant.
const String kApiBaseUrl =
    String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000');
