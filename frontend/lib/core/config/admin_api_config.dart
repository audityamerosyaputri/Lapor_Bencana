abstract final class AdminApiConfig {
  /// Override for other hosts/environments with `--dart-define=API_BASE_URL=...`.
  /// Keep the default for the existing local Admin web setup.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
}
