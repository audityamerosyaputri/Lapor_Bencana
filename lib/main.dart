import 'package:flutter/material.dart';

import 'auth_state.dart';
import 'app_navigator.dart';
import 'home_page.dart';
import 'login_page.dart';
import 'map/disaster_map_page.dart';
import 'map/map_models.dart';
import 'need_detail_page.dart';
import 'need_map_api_page.dart';
import 'need_map_page.dart';
import 'registration_page.dart';
import 'report_detail_page.dart';
import 'report_flow_page.dart';
import 'report_history_page.dart';
import 'report_status_page.dart';
import 'sos/sos_page.dart';
import 'sos/sos_completion_page.dart';
import 'models/report.dart';
import 'site_info_pages.dart';
import 'pending_route.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthState.instance.restoreSession();
  runApp(const LaporBencanaApp());
}

const primaryBlue = Color(0xFF1967C5);
const darkBlue = Color(0xFF06366F);
const paleBlue = Color(0xFFE4F0FD);
const darkNavy = Color(0xFF1B2B44);
const mutedText = Color(0xFF69778C);

class LaporBencanaApp extends StatelessWidget {
  const LaporBencanaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Lapor Bencana',
    navigatorKey: appNavigatorKey,
    debugShowCheckedModeBanner: false,
    routes: {
      '/landing': (_) => const LandingPage(),
      '/login': (_) => const LoginPage(),
      '/registration': (_) => const RegistrationPage(),
      '/privacy': (_) => const SiteLegalPage(title: 'Kebijakan Privasi'),
      '/terms': (_) => const SiteLegalPage(title: 'Syarat Layanan'),
      '/help': (_) =>
          const SiteInfoPage(title: 'Bantuan', activeMenu: 'Bantuan'),
    },
    onGenerateRoute: (settings) {
      const protectedRoutes = {
        '/home',
        '/map',
        '/profile',
        '/history',
        '/needs/map',
        '/needs/map/from-disaster',
        '/needs/detail',
        '/needs/detail/from-disaster',
        '/report/location',
        '/report/status',
        '/sos',
      };
      final isReportDetail =
          settings.name?.startsWith('/report/detail/') ?? false;
      final isSosCompletion =
          settings.name?.startsWith('/sos/complete/') ?? false;
      final isCommunityUser =
          AuthState.instance.isLoggedIn &&
          AuthState.instance.user?.roleSlug == 'masyarakat';
      if ((protectedRoutes.contains(settings.name) ||
              isReportDetail ||
              isSosCompletion) &&
          !isCommunityUser) {
        return MaterialPageRoute<void>(
          settings: RouteSettings(
            name: '/login',
            arguments: PendingRoute(
              settings.name ?? '/home',
              arguments: settings.arguments,
            ),
          ),
          builder: (_) => const LoginPage(),
        );
      }
      if (settings.name == '/home') {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const HomePage(),
        );
      }
      if (settings.name == '/report/location') {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ReportLocationPage(),
        );
      }
      if (settings.name == '/sos') {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SosEmergencyPage(),
        );
      }
      const sosCompletionPrefix = '/sos/complete/';
      if (settings.name?.startsWith(sosCompletionPrefix) ?? false) {
        final reportId = Uri.decodeComponent(
          settings.name!.substring(sosCompletionPrefix.length),
        );
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => SosCompletionPage(reportId: reportId),
        );
      }
      if (settings.name == '/map') {
        final focus = settings.arguments is DisasterMapFocus
            ? settings.arguments! as DisasterMapFocus
            : null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => DisasterMapPage(focus: focus),
        );
      }
      const detailPrefix = '/report/detail/';
      if (settings.name?.startsWith(detailPrefix) ?? false) {
        final reportId = Uri.decodeComponent(
          settings.name!.substring(detailPrefix.length),
        );
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ReportDetailPage(reportId: reportId),
        );
      }
      if (settings.name == '/profile') {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              const SiteInfoPage(title: 'Profil Saya', activeMenu: 'Profil'),
        );
      }
      if (settings.name == '/history') {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const ReportHistoryPage(),
        );
      }
      if (settings.name == '/needs/map') {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => NeedMapApiPage(
            initialReportId: settings.arguments is String
                ? settings.arguments! as String
                : null,
          ),
        );
      }
      if (settings.name == '/needs/map/from-disaster') {
        final arguments = settings.arguments is NeedMapArguments
            ? settings.arguments! as NeedMapArguments
            : null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => NeedMapPage(initialReport: arguments?.report),
        );
      }
      if (settings.name == '/needs/detail') {
        final regionId = settings.arguments is String
            ? settings.arguments! as String
            : null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              NeedDetailPage(region: NeedRegionStore.byId(regionId)),
        );
      }
      if (settings.name == '/needs/detail/from-disaster') {
        final arguments = settings.arguments is NeedDetailArguments
            ? settings.arguments! as NeedDetailArguments
            : null;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => NeedDetailPage(
            region: NeedRegionStore.byId(arguments?.regionId),
            report: arguments?.report,
            returnToDisasterMap: true,
          ),
        );
      }
      if (settings.name == '/report/status') {
        final initialReport = settings.arguments is Report
            ? settings.arguments! as Report
            : null;
        final mapReport = settings.arguments is DisasterMapReport
            ? settings.arguments! as DisasterMapReport
            : null;
        final reportId =
            initialReport?.id?.toString() ??
            mapReport?.id ??
            (settings.arguments is String ? settings.arguments! as String : '');
        if (mapReport != null && ReportStore.find(reportId) == null) {
          final draft = ReportDraft()
            ..reporterName = 'Pelapor simulasi'
            ..hazard = mapReport.hazard
            ..location = mapReport.location
            ..victimCount = '${mapReport.victimCount}';
          final coordinate = mapReport.coordinate;
          if (coordinate != null) {
            draft.coordinates = ReportCoordinates(
              latitude: coordinate.latitude,
              longitude: coordinate.longitude,
            );
          }
          draft.submissionResult = ReportSubmissionResult(
            reportId: reportId,
            reportNumber: 'SIM-${reportId.toUpperCase()}',
            isSimulation: mapReport.isSimulation,
            status: mapReport.status,
          );
          ReportStore.save(draft);
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ReportStatusPage(
            reportId: reportId,
            initialReport: initialReport,
          ),
        );
      }
      return null;
    },
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: primaryBlue),
      scaffoldBackgroundColor: Colors.white,
      fontFamily: 'Poppins',
    ),
    home: const LandingPage(),
  );
}

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  void _message(BuildContext context, String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));

  void _openRegistration(BuildContext context) {
    Navigator.of(context).pushNamed('/registration');
  }

  void _openLogin(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LoginPage()));
  }

  void _openHome(BuildContext context) {
    Navigator.of(context).pushNamed('/landing');
  }

  void _openReport(BuildContext context) {
    Navigator.of(context).pushNamed('/report/location');
  }

  void _openMap(BuildContext context) {
    Navigator.of(context).pushNamed('/map');
  }

  void _openPrivateMenu(BuildContext context, String route) {
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, box) {
        final mobile = box.maxWidth < 760;
        return SingleChildScrollView(
          child: Column(
            children: [
              _navbar(context, mobile),
              _hero(context, mobile),
              _stats(mobile),
              _benefits(mobile),
              const HomeFooter(),
            ],
          ),
        );
      },
    ),
  );

  Widget _navbar(BuildContext context, bool mobile) => Container(
    padding: EdgeInsets.symmetric(horizontal: mobile ? 20 : 54, vertical: 14),
    child: Row(
      children: [
        Image.asset(
          'assets/lapor_bencana_logo.png',
          width: 205,
          height: 41,
          fit: BoxFit.contain,
        ),
        const Spacer(),
        if (!mobile && MediaQuery.sizeOf(context).width >= 1050) ...[
          for (final label in [
            'Beranda',
            'Peta Bencana',
            'Riwayat',
            'Bantuan',
            'Profil',
          ])
            TextButton(
              onPressed: () {
                switch (label) {
                  case 'Beranda':
                    _openHome(context);
                  case 'Peta Bencana':
                    _openMap(context);
                  case 'Riwayat':
                    _openPrivateMenu(context, '/history');
                  case 'Bantuan':
                    Navigator.of(context).pushNamed('/help');
                  case 'Profil':
                    _openPrivateMenu(context, '/profile');
                  default:
                    _message(context, 'Menu $label');
                }
              },
              child: Text(
                label,
                style: const TextStyle(color: darkNavy, fontSize: 13),
              ),
            ),
          const SizedBox(width: 18),
          OutlinedButton(
            onPressed: () => _openLogin(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: darkNavy,
              side: const BorderSide(color: primaryBlue),
              shape: const StadiumBorder(),
            ),
            child: const Text('Masuk'),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: () => _openRegistration(context),
            style: FilledButton.styleFrom(
              backgroundColor: primaryBlue,
              shape: const StadiumBorder(),
            ),
            child: const Text('Daftar'),
          ),
        ] else
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: darkNavy),
            onSelected: (label) {
              if (label == 'Beranda') {
                _openHome(context);
              } else if (label == 'Peta Bencana') {
                _openMap(context);
              } else if (label == 'Riwayat') {
                _openPrivateMenu(context, '/history');
              } else if (label == 'Profil') {
                _openPrivateMenu(context, '/profile');
              } else if (label == 'Bantuan') {
                Navigator.of(context).pushNamed('/help');
              } else if (label == 'Masuk') {
                _openLogin(context);
              } else if (label == 'Daftar') {
                _openRegistration(context);
              } else {
                _message(context, 'Menu $label');
              }
            },
            itemBuilder: (context) => [
              for (final label in [
                'Beranda',
                'Peta Bencana',
                'Riwayat',
                'Bantuan',
                'Profil',
              ])
                PopupMenuItem(value: label, child: Text(label)),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'Masuk', child: Text('Masuk')),
              const PopupMenuItem(value: 'Daftar', child: Text('Daftar')),
            ],
          ),
      ],
    ),
  );

  Widget _hero(BuildContext context, bool mobile) => Container(
    width: double.infinity,
    color: paleBlue,
    padding: EdgeInsets.symmetric(
      horizontal: mobile ? 24 : 80,
      vertical: mobile ? 34 : 30,
    ),
    child: mobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heroText(context),
              const SizedBox(height: 28),
              _heroImage(),
            ],
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 850) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heroText(context),
                    const SizedBox(height: 28),
                    _heroImage(),
                  ],
                );
              }
              final imageWidth = constraints.maxWidth * 0.43;
              final boundedImageWidth = imageWidth > 540 ? 540.0 : imageWidth;
              final gap = constraints.maxWidth * 0.06;
              return Row(
                children: [
                  Expanded(child: _heroText(context)),
                  SizedBox(width: gap),
                  SizedBox(width: boundedImageWidth, child: _heroImage()),
                ],
              );
            },
          ),
  );

  Widget _heroText(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: darkBlue,
          borderRadius: BorderRadius.circular(30),
        ),
        child: const Text(
          'Respons Cepat 24/7',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
      const SizedBox(height: 24),
      Text(
        'Bersama Melindungi\nKorban Bencana',
        style: TextStyle(
          color: primaryBlue,
          fontSize: MediaQuery.sizeOf(context).width < 400 ? 34 : 42,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'Laporkan kondisi dan kebutuhan korban bencana\nsecara cepat, mudah, dan real-time.',
        style: TextStyle(color: darkNavy, height: 1.7, fontSize: 15),
      ),
      const SizedBox(height: 24),
      Wrap(
        spacing: 14,
        runSpacing: 10,
        children: [
          SizedBox(
            width: 208,
            height: 58,
            child: FilledButton(
              onPressed: () => _openReport(context),
              style: FilledButton.styleFrom(
                backgroundColor: primaryBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Buat Laporan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 172,
            height: 58,
            child: OutlinedButton(
              onPressed: () => _openMap(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryBlue,
                backgroundColor: Colors.white,
                side: const BorderSide(color: primaryBlue, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Lihat Peta',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _heroImage() => AspectRatio(
    aspectRatio: 1.39,
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F2744),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(100),
        child: Image.asset('assets/landing_home_hero.png', fit: BoxFit.contain),
      ),
    ),
  );

  Widget _stats(bool mobile) {
    const items = [
      ('1.240+', 'Laporan diterima'),
      ('980+', 'Korban tertangani'),
      ('34', 'Wilayah terjangkau'),
      ('24/7', 'Respons cepat'),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: mobile ? 18 : 48, vertical: 24),
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        runSpacing: 22,
        children: [
          for (final item in items)
            SizedBox(
              width: mobile ? 145 : 220,
              child: Column(
                children: [
                  Text(
                    item.$1,
                    style: const TextStyle(
                      color: darkBlue,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: mutedText, fontSize: 14),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _benefits(bool mobile) {
    const items = [
      (
        'assets/icons/home/reporting.png',
        'Pelaporan Cepat',
        'Laporkan kejadian dalam hitungan menit dari mana saja.',
      ),
      (
        'assets/icons/home/realtime_map.png',
        'Peta Real-time',
        'Pantau titik bencana terkini langsung dari peta interaktif.',
      ),
      (
        'assets/icons/home/targeted_aid.png',
        'Bantuan Terarah',
        'Kebutuhan korban tersalurkan tepat sasaran dan cepat.',
      ),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(mobile ? 24 : 70, 12, mobile ? 24 : 70, 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kenapa LaporBencana?',
            style: TextStyle(
              color: primaryBlue,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 24,
            runSpacing: 20,
            children: [
              for (final item in items)
                SizedBox(
                  width: mobile ? double.infinity : 400,
                  child: _LandingFeatureCard(
                    imagePath: item.$1,
                    title: item.$2,
                    description: item.$3,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LandingFeatureCard extends StatefulWidget {
  const _LandingFeatureCard({
    required this.imagePath,
    required this.title,
    required this.description,
  });

  final String imagePath;
  final String title;
  final String description;

  @override
  State<_LandingFeatureCard> createState() => _LandingFeatureCardState();
}

class _LandingFeatureCardState extends State<_LandingFeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: AnimatedSlide(
      offset: _hovered ? const Offset(0, -0.008) : Offset.zero,
      duration: const Duration(milliseconds: 150),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(22),
        constraints: const BoxConstraints(minHeight: 184),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: _hovered ? const Color(0xFFB9D3F2) : const Color(0xFFE6EBF2),
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _hovered
                  ? const Color(0x1017324D)
                  : const Color(0x0617324D),
              blurRadius: _hovered ? 12 : 8,
              offset: Offset(0, _hovered ? 4 : 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF3979B8),
                  child: Image.asset(
                    widget.imagePath,
                    width: 40,
                    height: 40,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: darkNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              widget.description,
              style: const TextStyle(
                color: mutedText,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
