// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

bool hasValidMapCoordinates(double? latitude, double? longitude) =>
    latitude != null &&
    longitude != null &&
    latitude.isFinite &&
    longitude.isFinite &&
    latitude >= -90 &&
    latitude <= 90 &&
    longitude >= -180 &&
    longitude <= 180;

/// Opens Google Maps directions for a coordinate after a user action.
///
/// On mobile browsers Google Maps' HTTPS URL can be handed off to the Maps app
/// when the device supports it. Returns false when the browser blocks the tab.
Future<bool> openGoogleMapsDirections({
  required double? latitude,
  required double? longitude,
  double? originLatitude,
  double? originLongitude,
}) async {
  if (!hasValidMapCoordinates(latitude, longitude)) return false;

  final parameters = <String, String>{
    'api': '1',
    'destination': '$latitude,$longitude',
    'travelmode': 'driving',
  };
  if (hasValidMapCoordinates(originLatitude, originLongitude)) {
    parameters['origin'] = '$originLatitude,$originLongitude';
  }
  final uri = Uri.https('www.google.com', '/maps/dir/', parameters);
  try {
    final opened = html.window.open(uri.toString(), '_blank') as dynamic;
    return opened != null;
  } catch (_) {
    return false;
  }
}
