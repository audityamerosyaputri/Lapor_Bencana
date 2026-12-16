import 'package:flutter/material.dart';

/// Raster icon used for Lapor Bencana content categories.
/// Generic UI actions should continue to use Material Icons.
class AppAssetIcon extends StatelessWidget {
  const AppAssetIcon(this.path, {this.size = 24, super.key});

  final String path;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/icons/$path.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}

String needIconAsset(String name) {
  final value = name.trim().toLowerCase();
  if (value.contains('air') || value.contains('minum')) {
    return 'needs/air';
  }
  if (value.contains('makan') || value.contains('beras')) {
    return 'needs/makanan';
  }
  if (value.contains('obat') || value.contains('medis')) {
    return 'needs/obat';
  }
  if (value.contains('pakaian') || value.contains('baju')) {
    return 'needs/pakaian';
  }
  if (value.contains('selimut')) {
    return 'needs/selimut';
  }
  if (value.contains('pengungsian') ||
      value.contains('tenda') ||
      value.contains('evakuasi')) {
    return 'needs/pengungsian';
  }
  return 'needs/lainnya';
}

String disasterIconAsset(String hazard) {
  final value = hazard.trim().toLowerCase();
  if (value.contains('banjir')) {
    return 'disaster/banjir';
  }
  if (value.contains('gempa')) {
    return 'disaster/gempa_bumi';
  }
  if (value.contains('longsor')) {
    return 'disaster/tanah_longsor';
  }
  if (value.contains('erupsi') || value.contains('gunung')) {
    return 'disaster/erupsi_gunung';
  }
  if (value.contains('angin')) {
    return 'disaster/angin_kencang';
  }
  if (value.contains('kebakaran')) {
    return 'disaster/kebakaran_hutan';
  }
  if (value.contains('tsunami')) {
    return 'disaster/tsunami';
  }
  if (value.contains('kering')) {
    return 'disaster/kekeringan';
  }
  return 'common/report';
}
