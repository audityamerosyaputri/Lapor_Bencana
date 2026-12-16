import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana/map/map_models.dart';
import 'package:lapor_bencana/map/osm_map_view.dart';

void main() {
  testWidgets('OsmMapView renders the current-user location marker', (
    WidgetTester tester,
  ) async {
    const location = MapCoordinate(-0.95, 100.35);
    final controller = OsmMapController(
      initialCenter: location,
      initialZoom: 13,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 400,
          height: 300,
          child: OsmMapView(
            controller: controller,
            userLocation: location,
            height: 300,
          ),
        ),
      ),
    );

    expect(find.byTooltip('Lokasi Anda'), findsOneWidget);
  });
}
