import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'map_models.dart';
import 'evacuation_point.dart';
import '../widgets/app_asset_icon.dart';

const _tileSize = 256.0;
const _mercatorLatitudeLimit = 85.05112878;

class OsmMapController extends ChangeNotifier {
  OsmMapController({
    MapCoordinate initialCenter = const MapCoordinate(-0.95, 100.35),
    int initialZoom = 6,
  }) : _center = initialCenter,
       _zoom = initialZoom.clamp(3, 18).toInt();

  MapCoordinate _center;
  int _zoom;

  MapCoordinate get center => _center;
  int get zoom => _zoom;

  void moveTo(MapCoordinate point, {int? zoom}) {
    _center = point;
    if (zoom != null) _zoom = zoom.clamp(3, 18).toInt();
    notifyListeners();
  }

  void zoomBy(int amount) {
    final next = (_zoom + amount).clamp(3, 18).toInt();
    if (next == _zoom) return;
    _zoom = next;
    notifyListeners();
  }

  void _setZoom(int value) {
    final next = value.clamp(3, 18).toInt();
    if (next == _zoom) return;
    _zoom = next;
    notifyListeners();
  }

  void _panByPixels(Offset delta) {
    final worldSize = _tileSize * (1 << _zoom);
    final centerPixel = _project(_center, _zoom);
    final nextX = (centerPixel.dx - delta.dx) % worldSize;
    final wrappedX = nextX < 0 ? nextX + worldSize : nextX;
    final nextY = (centerPixel.dy - delta.dy).clamp(0.0, worldSize);
    _center = _unproject(Offset(wrappedX, nextY), _zoom);
    notifyListeners();
  }
}

class OsmMapView extends StatefulWidget {
  const OsmMapView({
    this.controller,
    this.initialCenter = const MapCoordinate(-0.95, 100.35),
    this.initialZoom = 6,
    this.height = 300,
    this.borderRadius = 16,
    this.selectedLocation,
    this.selectedLocationLabel,
    this.onSelectedLocationTap,
    this.onSelectedLocationDragged,
    this.userLocation,
    this.reportMarkers = const [],
    this.evacuationMarkers = const [],
    this.selectedReportId,
    this.selectedEvacuationPointId,
    this.markerAssetsByReportId = const {},
    this.markerColorsByReportId = const {},
    this.onLocationSelected,
    this.onReportSelected,
    this.onEvacuationPointSelected,
    this.clusterReports = false,
    this.showReportTooltips = true,
    this.figmaMarkerStyle = false,
    this.onMapTap,
    this.allowParentScrollGestures = false,
    super.key,
  });

  final OsmMapController? controller;
  final MapCoordinate initialCenter;
  final int initialZoom;
  final double height;
  final double borderRadius;
  final MapCoordinate? selectedLocation;
  final String? selectedLocationLabel;
  final VoidCallback? onSelectedLocationTap;
  final ValueChanged<MapCoordinate>? onSelectedLocationDragged;
  final MapCoordinate? userLocation;
  final List<DisasterMapReport> reportMarkers;
  final List<EvacuationPoint> evacuationMarkers;
  final String? selectedReportId;
  final String? selectedEvacuationPointId;
  final Map<String, List<String>> markerAssetsByReportId;
  final Map<String, Color> markerColorsByReportId;
  final ValueChanged<MapCoordinate>? onLocationSelected;
  final ValueChanged<DisasterMapReport>? onReportSelected;
  final ValueChanged<EvacuationPoint>? onEvacuationPointSelected;
  final bool clusterReports;
  final bool showReportTooltips;
  final bool figmaMarkerStyle;
  final VoidCallback? onMapTap;
  final bool allowParentScrollGestures;

  @override
  State<OsmMapView> createState() => _OsmMapViewState();
}

class _OsmMapViewState extends State<OsmMapView> {
  late OsmMapController _controller;
  late bool _ownsController;
  bool _hasLoadedTile = false;
  bool _tileLoadFailed = false;
  double _gestureStartZoom = 6;
  final Map<int, Offset> _touchPointers = {};
  Offset? _touchStartPosition;
  Offset? _touchLastFocalPoint;
  double? _touchStartDistance;
  double _touchStartZoom = 6;
  bool? _touchPanHorizontally;

  @override
  void initState() {
    super.initState();
    _attachController(widget.controller);
  }

  @override
  void didUpdateWidget(covariant OsmMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onCameraChanged);
      if (_ownsController) _controller.dispose();
      _attachController(widget.controller);
    }
  }

  void _attachController(OsmMapController? controller) {
    _ownsController = controller == null;
    _controller =
        controller ??
        OsmMapController(
          initialCenter: widget.initialCenter,
          initialZoom: widget.initialZoom,
        );
    _controller.addListener(_onCameraChanged);
  }

  void _onCameraChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onCameraChanged);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      _controller.zoomBy(event.scrollDelta.dy < 0 ? 1 : -1);
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!widget.allowParentScrollGestures ||
        event.kind != PointerDeviceKind.touch) {
      return;
    }
    _touchPointers[event.pointer] = event.localPosition;
    if (_touchPointers.length == 1) {
      _touchStartPosition = event.localPosition;
      _touchPanHorizontally = null;
    } else if (_touchPointers.length == 2) {
      final points = _touchPointers.values.toList(growable: false);
      _touchStartDistance = (points[0] - points[1]).distance;
      _touchStartZoom = _controller.zoom.toDouble();
      _touchLastFocalPoint = (points[0] + points[1]) / 2;
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!widget.allowParentScrollGestures ||
        event.kind != PointerDeviceKind.touch ||
        !_touchPointers.containsKey(event.pointer)) {
      return;
    }
    _touchPointers[event.pointer] = event.localPosition;
    if (_touchPointers.length >= 2) {
      final points = _touchPointers.values.take(2).toList(growable: false);
      final distance = (points[0] - points[1]).distance;
      final focalPoint = (points[0] + points[1]) / 2;
      final previousFocalPoint = _touchLastFocalPoint;
      if (previousFocalPoint != null) {
        final delta = focalPoint - previousFocalPoint;
        _controller._panByPixels(Offset(delta.dx, 0));
      }
      final startDistance = _touchStartDistance;
      if (startDistance != null && startDistance > 0 && distance > 0) {
        final zoomDelta = math.log(distance / startDistance) / math.ln2;
        _controller._setZoom((_touchStartZoom + zoomDelta).round());
      }
      _touchLastFocalPoint = focalPoint;
      return;
    }

    final start = _touchStartPosition;
    if (start == null) return;
    final totalDelta = event.localPosition - start;
    if (_touchPanHorizontally == null && totalDelta.distance > 8) {
      _touchPanHorizontally = totalDelta.dx.abs() > totalDelta.dy.abs();
    }
    if (_touchPanHorizontally == true) {
      _controller._panByPixels(event.delta);
    }
  }

  void _onPointerEnd(PointerEvent event) {
    if (event.kind != PointerDeviceKind.touch ||
        !_touchPointers.containsKey(event.pointer)) {
      return;
    }
    _touchPointers.remove(event.pointer);
    if (_touchPointers.length == 1) {
      _touchStartPosition = _touchPointers.values.first;
      _touchPanHorizontally = null;
    } else if (_touchPointers.isEmpty) {
      _touchStartPosition = null;
      _touchLastFocalPoint = null;
      _touchStartDistance = null;
      _touchPanHorizontally = null;
    }
  }

  void _onTap(TapUpDetails details, Size size) {
    widget.onLocationSelected?.call(
      _coordinateAt(
        details.localPosition,
        size,
        _controller.center,
        _controller.zoom,
      ),
    );
    widget.onMapTap?.call();
  }

  void _onScaleStart(ScaleStartDetails details) {
    _gestureStartZoom = _controller.zoom.toDouble();
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final zoomDelta = math.log(details.scale) / math.ln2;
    _controller._setZoom((_gestureStartZoom + zoomDelta).round());
    if (details.focalPointDelta != Offset.zero) {
      _controller._panByPixels(details.focalPointDelta);
    }
  }

  void _markTileLoaded() {
    if (_hasLoadedTile) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasLoadedTile) setState(() => _hasLoadedTile = true);
    });
  }

  void _markTileFailed() {
    if (_tileLoadFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_tileLoadFailed) setState(() => _tileLoadFailed = true);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    width: double.infinity,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, widget.height);
        final centerPixel = _project(_controller.center, _controller.zoom);
        final minX = ((centerPixel.dx - size.width / 2) / _tileSize).floor();
        final maxX = ((centerPixel.dx + size.width / 2) / _tileSize).floor();
        final minY = math.max(
          0,
          ((centerPixel.dy - size.height / 2) / _tileSize).floor(),
        );
        final maxY = math.min(
          (1 << _controller.zoom) - 1,
          ((centerPixel.dy + size.height / 2) / _tileSize).floor(),
        );
        final projectedReports = <_ProjectedReport>[];
        for (final marker in widget.reportMarkers) {
          final coordinate = marker.coordinate;
          if (coordinate == null) continue;
          final pixel = _nearestWorldPixel(
            coordinate,
            _controller.zoom,
            centerPixel.dx,
          );
          final x = pixel.dx - centerPixel.dx + size.width / 2;
          final y = pixel.dy - centerPixel.dy + size.height / 2;
          if (x < -25 ||
              x > size.width + 25 ||
              y < -44 ||
              y > size.height + 8) {
            continue;
          }
          projectedReports.add(_ProjectedReport(marker, Offset(x, y)));
        }
        final markerGroups = widget.clusterReports
            ? _groupNearbyReports(projectedReports)
            : projectedReports.map((item) => [item]).toList(growable: false);
        final reportWidgets = <Widget>[];
        for (final group in markerGroups) {
          final marker = group.first.report;
          final position = Offset(
            group.map((item) => item.position.dx).reduce((a, b) => a + b) /
                group.length,
            group.map((item) => item.position.dy).reduce((a, b) => a + b) /
                group.length,
          );
          final victimCount = group.fold<int>(
            0,
            (sum, item) => sum + item.report.victimCount,
          );
          final clustered = group.length > 1;
          final selectedMarker =
              widget.selectedReportId == marker.id && !clustered;
          final markerAssets = widget.markerAssetsByReportId[marker.id];
          final markerColor = widget.markerColorsByReportId[marker.id];
          final diamondMarker =
              widget.figmaMarkerStyle && marker.hazard == 'Tanah Longsor';
          final horizontalAnchor = clustered
              ? (widget.figmaMarkerStyle ? 36 : 22)
              : (selectedMarker ? 26 : (widget.figmaMarkerStyle ? 20 : 18));
          final verticalAnchor = clustered
              ? (widget.figmaMarkerStyle ? 36 : 42)
              : (selectedMarker
                    ? 45
                    : (diamondMarker
                          ? 20
                          : (widget.figmaMarkerStyle ? 45 : 38)));
          reportWidgets.add(
            Positioned(
              left: position.dx - horizontalAnchor,
              top: position.dy - verticalAnchor,
              child: Tooltip(
                triggerMode: widget.showReportTooltips
                    ? null
                    : TooltipTriggerMode.manual,
                message: clustered
                    ? '${group.length} laporan, $victimCount korban'
                    : '${marker.hazard}: ${marker.location}',
                child: GestureDetector(
                  onTap: widget.onReportSelected == null
                      ? null
                      : () => widget.onReportSelected!(marker),
                  child: selectedMarker
                      ? Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color(0x331768C1),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                            ),
                            _ReportMarker(
                              report: marker,
                              figmaStyle: widget.figmaMarkerStyle,
                              assetsOverride: markerAssets,
                              colorOverride: markerColor,
                            ),
                          ],
                        )
                      : _ReportMarker(
                          report: marker,
                          victimCount: clustered ? group.length : null,
                          isCluster: clustered,
                          figmaStyle: widget.figmaMarkerStyle,
                          assetsOverride: markerAssets,
                          colorOverride: markerColor,
                        ),
                ),
              ),
            ),
          );
        }
        final evacuationWidgets = <Widget>[];
        for (final point in widget.evacuationMarkers) {
          if (!point.isActive ||
              !hasValidCoordinates(point.latitude, point.longitude)) {
            continue;
          }
          final pixel = _nearestWorldPixel(
            point.coordinate,
            _controller.zoom,
            centerPixel.dx,
          );
          final x = pixel.dx - centerPixel.dx + size.width / 2;
          final y = pixel.dy - centerPixel.dy + size.height / 2;
          if (x < -25 ||
              x > size.width + 25 ||
              y < -25 ||
              y > size.height + 25) {
            continue;
          }
          final selected = point.id == widget.selectedEvacuationPointId;
          evacuationWidgets.add(
            Positioned(
              left: x - 24,
              top: y - 24,
              child: Semantics(
                button: true,
                label: 'Titik evakuasi: ${point.name}',
                child: Tooltip(
                  message: 'Titik evakuasi: ${point.name}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onEvacuationPointSelected == null
                        ? null
                        : () => widget.onEvacuationPointSelected!(point),
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF16866B),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? const Color(0xFFFFC857)
                              : Colors.white,
                          width: selected ? 3 : 2,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 5),
                        ],
                      ),
                      child: const ExcludeSemantics(
                        child: Icon(
                          Icons.home_work_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        final selected = widget.selectedLocation;
        Widget? selectedWidget;
        if (selected != null) {
          final pixel = _nearestWorldPixel(
            selected,
            _controller.zoom,
            centerPixel.dx,
          );
          final x = pixel.dx - centerPixel.dx + size.width / 2;
          final y = pixel.dy - centerPixel.dy + size.height / 2;
          if (x >= -24 &&
              x <= size.width + 24 &&
              y >= -48 &&
              y <= size.height + 8) {
            selectedWidget = Positioned(
              left: x - 20,
              top: y - 46,
              child: Tooltip(
                message: widget.selectedLocationLabel ?? 'Lokasi laporan',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onSelectedLocationTap,
                  onPanUpdate: widget.onSelectedLocationDragged == null
                      ? null
                      : (details) {
                          final renderBox = context.findRenderObject();
                          if (renderBox is! RenderBox) return;
                          final localPosition = renderBox.globalToLocal(
                            details.globalPosition,
                          );
                          if (!(Offset.zero & size).contains(localPosition)) {
                            return;
                          }
                          widget.onSelectedLocationDragged!(
                            _coordinateAt(
                              localPosition,
                              size,
                              _controller.center,
                              _controller.zoom,
                            ),
                          );
                        },
                  child: const AppAssetIcon('common/location', size: 42),
                ),
              ),
            );
          }
        }

        final userLocation = widget.userLocation;
        Widget? userLocationWidget;
        if (userLocation != null &&
            hasValidCoordinates(
              userLocation.latitude,
              userLocation.longitude,
            )) {
          final pixel = _nearestWorldPixel(
            userLocation,
            _controller.zoom,
            centerPixel.dx,
          );
          final x = pixel.dx - centerPixel.dx + size.width / 2;
          final y = pixel.dy - centerPixel.dy + size.height / 2;
          if (x >= -20 &&
              x <= size.width + 20 &&
              y >= -20 &&
              y <= size.height + 20) {
            userLocationWidget = Positioned(
              left: x - 18,
              top: y - 18,
              child: Semantics(
                container: true,
                label: 'Lokasi Anda',
                child: Tooltip(
                  message: 'Lokasi Anda',
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFF1768C1),
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: Colors.white, width: 3),
                        ),
                        boxShadow: [
                          BoxShadow(color: Colors.black26, blurRadius: 5),
                        ],
                      ),
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.my_location,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: Listener(
            onPointerSignal: _onPointerSignal,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerEnd,
            onPointerCancel: _onPointerEnd,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _onTap(details, size),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                supportedDevices: widget.allowParentScrollGestures
                    ? const {PointerDeviceKind.mouse, PointerDeviceKind.stylus}
                    : null,
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned.fill(
                      child: ColoredBox(color: const Color(0xFFE5EEF1)),
                    ),
                    for (var x = minX; x <= maxX; x++)
                      for (var y = minY; y <= maxY; y++)
                        Positioned(
                          left: x * _tileSize - centerPixel.dx + size.width / 2,
                          top: y * _tileSize - centerPixel.dy + size.height / 2,
                          width: _tileSize,
                          height: _tileSize,
                          child: _tile(x, y, _controller.zoom),
                        ),
                    ...reportWidgets,
                    ...evacuationWidgets,
                    ?userLocationWidget,
                    ?selectedWidget,
                    if (!_hasLoadedTile && !_tileLoadFailed)
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                    if (_tileLoadFailed)
                      Positioned(
                        top: 10,
                        left: 10,
                        right: 10,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Sebagian ubin peta gagal dimuat. Periksa koneksi internet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF17385D),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 5,
                      bottom: 5,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          color: Colors.white.withValues(alpha: 0.9),
                          child: const Text(
                            '© OpenStreetMap contributors',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF17385D),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _tile(int x, int y, int zoom) {
    final tileCount = 1 << zoom;
    final wrappedX = ((x % tileCount) + tileCount) % tileCount;
    final url = 'https://tile.openstreetmap.org/$zoom/$wrappedX/$y.png';
    return Image.network(
      url,
      fit: BoxFit.cover,
      frameBuilder: (context, child, frame, synchronous) {
        if (frame != null) _markTileLoaded();
        if (frame != null || synchronous) return child;
        return const ColoredBox(
          color: Color(0xFFE5EEF1),
          child: Center(
            child: SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 1.5),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        _markTileFailed();
        return const ColoredBox(color: Color(0xFFDCE8EB));
      },
    );
  }
}

class _ReportMarker extends StatelessWidget {
  const _ReportMarker({
    required this.report,
    this.victimCount,
    this.isCluster = false,
    this.figmaStyle = false,
    this.assetsOverride,
    this.colorOverride,
  });

  final DisasterMapReport report;
  final int? victimCount;
  final bool isCluster;
  final bool figmaStyle;
  final List<String>? assetsOverride;
  final Color? colorOverride;

  @override
  Widget build(BuildContext context) {
    if (assetsOverride != null && !figmaStyle && !isCluster) {
      final assets = assetsOverride!;
      final shownIcons = assets.take(3).toList(growable: false);
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: colorOverride ?? report.markerColor,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
        child: Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 0,
            runSpacing: -2,
            children: [
              for (final asset in shownIcons)
                AppAssetIcon(asset, size: assets.length == 1 ? 20 : 13),
              if (assets.length > shownIcons.length)
                Text(
                  '+${assets.length - shownIcons.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
      );
    }
    if (figmaStyle && isCluster) {
      return SizedBox.square(
        dimension: 72,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0x55F5222D),
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF5222D),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 4),
                ],
              ),
              child: Text(
                '${victimCount ?? 0}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (figmaStyle) {
      if (report.hazard == 'Tanah Longsor') {
        return SizedBox.square(
          dimension: 40,
          child: Center(
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: report.markerColor,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 4),
                  ],
                ),
                child: Transform.rotate(
                  angle: -math.pi / 4,
                  child: AppAssetIcon(
                    disasterIconAsset(report.hazard),
                    size: 17,
                  ),
                ),
              ),
            ),
          ),
        );
      }
      return SizedBox(
        width: 40,
        height: 46,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.location_on,
              color: report.markerColor,
              size: 42,
              shadows: const [Shadow(color: Colors.white, blurRadius: 2)],
            ),
            Positioned(
              top: 6,
              child: AppAssetIcon(disasterIconAsset(report.hazard), size: 13),
            ),
          ],
        ),
      );
    }
    return Container(
      width: isCluster ? 44 : 34,
      height: isCluster ? 44 : 34,
      decoration: BoxDecoration(
        color: report.markerColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      child: victimCount == null
          ? AppAssetIcon(disasterIconAsset(report.hazard), size: 18)
          : Center(
              child: Text(
                '$victimCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
    );
  }
}

class _ProjectedReport {
  const _ProjectedReport(this.report, this.position);
  final DisasterMapReport report;
  final Offset position;
}

List<List<_ProjectedReport>> _groupNearbyReports(
  List<_ProjectedReport> reports,
) {
  final groups = <List<_ProjectedReport>>[];
  for (final report in reports) {
    List<_ProjectedReport>? nearest;
    for (final group in groups) {
      final center = Offset(
        group.map((item) => item.position.dx).reduce((a, b) => a + b) /
            group.length,
        group.map((item) => item.position.dy).reduce((a, b) => a + b) /
            group.length,
      );
      if ((center - report.position).distance <= 48) {
        nearest = group;
        break;
      }
    }
    if (nearest == null) {
      nearest = <_ProjectedReport>[];
      groups.add(nearest);
    }
    nearest.add(report);
  }
  return groups;
}

Offset _project(MapCoordinate point, int zoom) {
  final worldSize = _tileSize * (1 << zoom);
  final longitude = point.longitude.clamp(-180.0, 180.0).toDouble();
  final latitude = point.latitude
      .clamp(-_mercatorLatitudeLimit, _mercatorLatitudeLimit)
      .toDouble();
  final x = (longitude + 180) / 360 * worldSize;
  final sine = math.sin(latitude * math.pi / 180);
  final y =
      (0.5 - math.log((1 + sine) / (1 - sine)) / (4 * math.pi)) * worldSize;
  return Offset(x, y.clamp(0.0, worldSize).toDouble());
}

MapCoordinate _unproject(Offset pixel, int zoom) {
  final worldSize = _tileSize * (1 << zoom);
  final longitude = pixel.dx / worldSize * 360 - 180;
  final n = math.pi - 2 * math.pi * pixel.dy / worldSize;
  final sinh = (math.exp(n) - math.exp(-n)) / 2;
  final latitude = 180 / math.pi * math.atan(sinh);
  return MapCoordinate(latitude, longitude);
}

Offset _nearestWorldPixel(MapCoordinate point, int zoom, double centerX) {
  final pixel = _project(point, zoom);
  final worldSize = _tileSize * (1 << zoom);
  final offset = ((centerX - pixel.dx) / worldSize).round();
  return Offset(pixel.dx + offset * worldSize, pixel.dy);
}

MapCoordinate _coordinateAt(
  Offset local,
  Size size,
  MapCoordinate center,
  int zoom,
) {
  final centerPixel = _project(center, zoom);
  final worldSize = _tileSize * (1 << zoom);
  final x = (centerPixel.dx + local.dx - size.width / 2) % worldSize;
  final wrappedX = x < 0 ? x + worldSize : x;
  final y = (centerPixel.dy + local.dy - size.height / 2).clamp(0.0, worldSize);
  return _unproject(Offset(wrappedX, y), zoom);
}
