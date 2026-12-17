/// Override with --dart-define=API_BASE_URL for the target device or server.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000/api',
);

/// Override with --dart-define=API_BASE_URL for the target device or server.
const String laporanBencanaApiUrl = '$apiBaseUrl/reports';

String laporanFotoUrl(String path) {
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  final name = path.split('/').last;
  return '$apiBaseUrl/report-photos/${Uri.encodeComponent(name)}';
}
