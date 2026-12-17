import 'reporter_bell.dart';
import 'dart:async' show TimeoutException, Timer;
import 'dart:convert';
import 'dart:io' as io;

import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config/api_config.dart' as api;
import 'services/auth_service.dart';

part 'pages/entry_pages.dart';
part 'pages/navigation_home_pages.dart';
part 'pages/sos_one_tap_page.dart';
part 'pages/map_pages.dart';
part 'models/report_pages.dart';
part 'models/emergency_priority.dart';
part 'models/evacuation_point_utils.dart';
part 'data/safety_guides.dart';
part 'pages/history_page.dart';
part 'pages/emergency_assistance_pages.dart';
part 'pages/help_pages.dart';
part 'widgets/shared_widgets.dart';

void main() => runApp(
  DevicePreview(
    // Bingkai HP hanya aktif di Chrome saat debug.
    // Di HP asli, emulator, atau APK, aplikasi tampil normal tanpa bingkai.
    enabled: kDebugMode && kIsWeb,
    builder: (context) => const LaporBencanaApp(),
  ),
);

const navy = Color(0xFF073B70);
const blue = Color(0xFF0866D8);
const muted = Color(0xFF718096);
const paleBlue = Color(0xFFE6F1FC);
const bg = Color(0xFFF5F7FA);
const line = Color(0xFFDCE5EF);

class LaporBencanaApp extends StatefulWidget {
  const LaporBencanaApp({super.key});

  @override
  State<LaporBencanaApp> createState() => _LaporBencanaAppState();
}

class _LaporBencanaAppState extends State<LaporBencanaApp> {
  late final AuthSession _authSession = AuthSession()..restore();

  @override
  void dispose() {
    _authSession.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Lapor Bencana',
    locale: DevicePreview.locale(context),
    builder: DevicePreview.appBuilder,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: blue),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: navy,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: navy,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    home: AuthGate(session: _authSession),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.session});

  final AuthSession session;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      if (widget.session.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return widget.session.isAuthenticated
          ? MainNavigation(session: widget.session)
          : AuthPage(session: widget.session);
    },
  );
}
