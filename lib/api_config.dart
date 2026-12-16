/// API endpoint for the Laravel server.
class ApiConfig {
  ApiConfig._();

  /// Override for other hosts/environments with `--dart-define=API_BASE_URL=...`.
  /// Keep the default for the existing local community web setup.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api',
  );
  static const int communityPort = 8080;
  static const int adminPort = 8081;
}
