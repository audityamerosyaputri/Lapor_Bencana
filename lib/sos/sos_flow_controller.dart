import 'dart:async';

import 'package:flutter/foundation.dart';

import '../map/map_models.dart';
import '../models/disaster_category.dart';
import '../services/api_client.dart';
import '../services/report_submission_api.dart';

enum SosStage {
  countdown,
  acquiringLocation,
  sending,
  locationUnavailable,
  failed,
  success,
  cancelled,
}

typedef SosLocationProvider = Future<MapCoordinate> Function();
typedef SosCategoriesProvider = Future<List<DisasterCategory>> Function();
typedef SosReportSubmitter = Future<ReportApiSubmission> Function(
  Map<String, String> fields,
);

class SosFlowController extends ChangeNotifier {
  SosFlowController({
    required this.locationProvider,
    required this.categoriesProvider,
    required this.submitReport,
    this.countdownSeconds = 5,
    this.tickInterval = const Duration(seconds: 1),
  }) : remainingSeconds = countdownSeconds;

  final SosLocationProvider locationProvider;
  final SosCategoriesProvider categoriesProvider;
  final SosReportSubmitter submitReport;
  final int countdownSeconds;
  final Duration tickInterval;

  SosStage stage = SosStage.countdown;
  int remainingSeconds;
  String? message;
  int? failureStatusCode;
  ReportApiSubmission? result;
  MapCoordinate? coordinate;
  DisasterCategory? category;
  int sendAttempts = 0;

  Timer? _timer;
  Future<MapCoordinate?>? _locationFuture;
  Future<List<DisasterCategory>?>? _categoriesFuture;
  Object? _locationFailure;
  bool _cancelled = false;
  bool _sending = false;
  bool _disposed = false;

  void start() {
    if (_disposed || stage != SosStage.countdown || _timer != null) return;
    _beginConcurrentLookups();
    if (countdownSeconds <= 0) {
      unawaited(_finishCountdown());
      return;
    }
    _timer = Timer.periodic(tickInterval, (timer) {
      if (_cancelled || _disposed) {
        timer.cancel();
        return;
      }
      remainingSeconds = (remainingSeconds - 1)
          .clamp(0, countdownSeconds)
          .toInt();
      _notify();
      if (remainingSeconds == 0) {
        timer.cancel();
        _timer = null;
        unawaited(_finishCountdown());
      }
    });
  }

  void _beginConcurrentLookups() {
    _locationFailure = null;
    _locationFuture = Future<MapCoordinate>.sync(locationProvider).then(
      (value) {
        return value;
      },
      onError: (Object error, StackTrace _) {
        _locationFailure = error;
        return null;
      },
    );
    _categoriesFuture = Future<List<DisasterCategory>>.sync(categoriesProvider)
        .then((value) {
          return value;
        }, onError: (Object _) => null);
  }

  Future<void> _finishCountdown() async {
    if (_cancelled || _disposed || _sending) return;
    stage = SosStage.acquiringLocation;
    _notify();
    final coordinates = await _locationFuture;
    if (_cancelled || _disposed) return;
    if (coordinates == null || !_validCoordinate(coordinates)) {
      stage = SosStage.locationUnavailable;
      message = _locationFailure is SosLocationPermissionDenied
          ? 'Izin lokasi ditolak. Aktifkan izin Lokasi untuk situs ini di Chrome, lalu coba lagi.'
          : 'Lokasi belum tersedia. Pastikan layanan lokasi aktif dan coba lagi.';
      _notify();
      return;
    }
    coordinate = coordinates;

    final categories = await _categoriesFuture;
    if (_cancelled || _disposed) return;
    if (categories == null) {
      _fail('Kategori darurat gagal dimuat. Periksa koneksi lalu coba lagi.');
      return;
    }
    category = findSosCategory(categories);
    if (category == null) {
      _fail(
        'Kategori Bencana Lainnya tidak tersedia di server. SOS tidak dikirim.',
      );
      return;
    }
    await _send(coordinates, category!);
  }

  Future<void> _send(
    MapCoordinate coordinates,
    DisasterCategory category,
  ) async {
    if (_sending || _cancelled || _disposed) return;
    _sending = true;
    stage = SosStage.sending;
    message = null;
    failureStatusCode = null;
    sendAttempts++;
    _notify();
    try {
      final response = await submitReport(
        buildSosReportFields(category, coordinates),
      );
      if (_cancelled || _disposed) return;
      if (response.reportId.trim().isEmpty ||
          response.reportNumber.trim().isEmpty) {
        throw const ApiException(
          'Server belum mengonfirmasi nomor laporan SOS.',
        );
      }
      result = response;
      stage = SosStage.success;
    } on ApiException catch (error) {
      if (_cancelled || _disposed) return;
      failureStatusCode = error.statusCode;
      message = error.statusCode == 401
          ? 'Sesi login berakhir. Silakan masuk kembali sebelum mengirim SOS.'
          : error.message;
      stage = SosStage.failed;
    } catch (_) {
      if (_cancelled || _disposed) return;
      message = 'SOS belum terkirim. Periksa koneksi lalu coba lagi.';
      stage = SosStage.failed;
    } finally {
      _sending = false;
      _notify();
    }
  }

  Future<void> retryLocation() async {
    if (_disposed || stage != SosStage.locationUnavailable) return;
    await restart();
  }

  Future<void> restart() async {
    if (_disposed || _sending || stage == SosStage.success) return;
    _cancelled = false;
    stage = SosStage.countdown;
    remainingSeconds = countdownSeconds;
    message = null;
    failureStatusCode = null;
    coordinate = null;
    category = null;
    result = null;
    _notify();
    start();
  }

  Future<void> retrySend() async {
    final coordinates = coordinate;
    final selectedCategory = category;
    if (_disposed ||
        stage != SosStage.failed ||
        coordinates == null ||
        selectedCategory == null ||
        _sending ||
        sendAttempts > 0) {
      return;
    }
    await _send(coordinates, selectedCategory);
  }

  bool cancel() {
    if (_disposed || stage == SosStage.sending || stage == SosStage.success) {
      return false;
    }
    _cancelled = true;
    _timer?.cancel();
    _timer = null;
    stage = SosStage.cancelled;
    _notify();
    return true;
  }

  void _fail(String text) {
    message = text;
    stage = SosStage.failed;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelled = true;
    _timer?.cancel();
    super.dispose();
  }
}

DisasterCategory? findSosCategory(List<DisasterCategory> categories) {
  for (final category in categories) {
    if (!category.isActive) continue;
    final normalizedName = category.name.trim().toLowerCase();
    final normalizedSlug = category.slug.trim().toLowerCase();
    if (normalizedName == 'bencana lainnya' ||
        normalizedSlug == 'bencana-lainnya') {
      return category;
    }
  }
  return null;
}

Map<String, String> buildSosReportFields(
  DisasterCategory category,
  MapCoordinate coordinate,
) => {
  // Laravel's existing /reports endpoint accepts category_id, not `kind`.
  'category_id': '${category.id}',
  'title': 'SOS - Butuh bantuan segera',
  'description': 'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.',
  'victim_count': '0',
  'latitude': '${coordinate.latitude}',
  'longitude': '${coordinate.longitude}',
  'location_address':
      'Koordinat: ${coordinate.latitude}, ${coordinate.longitude}',
};

bool _validCoordinate(MapCoordinate coordinate) =>
    coordinate.latitude.isFinite &&
    coordinate.longitude.isFinite &&
    coordinate.latitude >= -90 &&
    coordinate.latitude <= 90 &&
    coordinate.longitude >= -180 &&
    coordinate.longitude <= 180;

class SosLocationPermissionDenied implements Exception {
  const SosLocationPermissionDenied();
}
