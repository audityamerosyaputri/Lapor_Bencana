import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

final Set<String> _registeredMapViews = {};

class AdminOsmMap extends StatelessWidget {
  const AdminOsmMap({
    required this.latitude,
    required this.longitude,
    required this.viewId,
    super.key,
  });

  final double latitude;
  final double longitude;
  final String viewId;

  String get _viewType => 'admin-osm-map-$viewId';

  void _registerView() {
    if (!_registeredMapViews.add(_viewType)) return;

    final latitudeOffset = 0.012;
    final longitudeOffset = 0.012;
    final west = (longitude - longitudeOffset).clamp(-180.0, 180.0);
    final east = (longitude + longitudeOffset).clamp(-180.0, 180.0);
    final south = (latitude - latitudeOffset).clamp(-90.0, 90.0);
    final north = (latitude + latitudeOffset).clamp(-90.0, 90.0);
    final mapUrl = Uri.https(
      'www.openstreetmap.org',
      '/export/embed.html',
      {
        'bbox': '$west,$south,$east,$north',
        'layer': 'mapnik',
        'marker': '$latitude,$longitude',
      },
    );

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final iframe = web.HTMLIFrameElement()
        ..src = mapUrl.toString()
        ..title = 'Peta lokasi laporan'
        ..setAttribute('loading', 'lazy');
      iframe.style
        ..border = '0'
        ..width = '100%'
        ..height = '100%';
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    _registerView();
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox.expand(child: HtmlElementView(viewType: _viewType)),
    );
  }
}
