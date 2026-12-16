// Browser-only services used by the Flutter Web map.
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

import 'map_models.dart';

class GeocodedLocation {
  const GeocodedLocation({required this.coordinate, required this.label});

  final MapCoordinate coordinate;
  final String label;
}

class NominatimGeocodingService {
  Future<void> _requestQueue = Future<void>.value();
  DateTime? _lastRequest;

  Future<List<GeocodedLocation>> search(String query) => _throttled(() async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'jsonv2',
      'limit': '5',
      'addressdetails': '1',
    });
    final response = await html.HttpRequest.request(
      uri.toString(),
      requestHeaders: const {'Accept': 'application/json'},
    );
    final data = jsonDecode(response.responseText ?? '[]') as List<dynamic>;
    return data
        .map((entry) {
          final result = entry as Map<String, dynamic>;
          return GeocodedLocation(
            coordinate: MapCoordinate(
              double.parse(result['lat'] as String),
              double.parse(result['lon'] as String),
            ),
            label: result['display_name'] as String? ?? query,
          );
        })
        .toList(growable: false);
  });

  Future<String?> reverse(MapCoordinate coordinate) => _throttled(() async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': coordinate.latitude.toString(),
      'lon': coordinate.longitude.toString(),
      'format': 'jsonv2',
      'zoom': '18',
      'addressdetails': '1',
    });
    final response = await html.HttpRequest.request(
      uri.toString(),
      requestHeaders: const {'Accept': 'application/json'},
    );
    final data = jsonDecode(response.responseText ?? '{}');
    if (data is! Map<String, dynamic>) return null;
    return data['display_name'] as String?;
  });

  Future<T> _throttled<T>(Future<T> Function() request) {
    final completer = Completer<T>();
    _requestQueue = _requestQueue.then((_) async {
      final previous = _lastRequest;
      if (previous != null) {
        final wait =
            const Duration(milliseconds: 1100) -
            DateTime.now().difference(previous);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
      }
      _lastRequest = DateTime.now();
      try {
        completer.complete(await request());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}

class DeviceLocationService {
  Future<MapCoordinate> currentLocation() async {
    late html.Geoposition position;
    try {
      position = await html.window.navigator.geolocation.getCurrentPosition(
        enableHighAccuracy: true,
        timeout: const Duration(seconds: 15),
        maximumAge: const Duration(minutes: 1),
      );
    } catch (error) {
      if (error is html.PositionError &&
          error.code == html.PositionError.PERMISSION_DENIED) {
        throw const DeviceLocationPermissionDenied();
      }
      if (error is html.PositionError &&
          error.code == html.PositionError.POSITION_UNAVAILABLE) {
        throw const DeviceLocationUnavailable();
      }
      if (error is html.PositionError &&
          error.code == html.PositionError.TIMEOUT) {
        throw const DeviceLocationTimeout();
      }
      rethrow;
    }
    final latitude = position.coords?.latitude;
    final longitude = position.coords?.longitude;
    if (latitude == null || longitude == null) {
      throw StateError('Browser did not return location coordinates.');
    }
    return MapCoordinate(latitude.toDouble(), longitude.toDouble());
  }
}

class DeviceLocationPermissionDenied implements Exception {
  const DeviceLocationPermissionDenied();
}

class DeviceLocationUnavailable implements Exception {
  const DeviceLocationUnavailable();
}

class DeviceLocationTimeout implements Exception {
  const DeviceLocationTimeout();
}
