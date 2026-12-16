// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

import 'package:flutter/material.dart';

import 'home_page.dart' show HomeFooterScrollView;
import 'report_flow_page.dart' show ReportNavbar;
import 'widgets/app_asset_icon.dart';

const _helpBlue = Color(0xFF1768C1);
const _helpNavy = Color(0xFF17385D);
const _helpMuted = Color(0xFF8193AA);
const _helpBorder = Color(0xFFDCE5EF);
const _helpCanvas = Color(0xFFF3F6FA);

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  void _goHome() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => route.isFirst);

  void _call(String number) {
    final dialNumber = number.replaceAll(RegExp(r'[^+0-9]'), '');
    try {
      html.window.open('tel:$dialNumber', '_self');
    } catch (_) {
      // Some browsers do not support a telephone handoff.
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Jika perangkat mendukung, aplikasi telepon akan dibuka untuk $number.',
          ),
        ),
      );
  }

  void _openReport() => Navigator.of(context).pushNamed('/report/location');

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _helpCanvas,
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Bantuan',
          onLogoTap: _goHome,
          onHomeTap: _goHome,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 950;
              return HomeFooterScrollView(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 20 : 60,
                    38,
                    compact ? 20 : 60,
                    56,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bantuan — Kontak Darurat',
                            style: TextStyle(
                              color: _helpBlue,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Hubungi petugas di Padang dengan satu ketukan saat situasi mendesak.',
                            style: TextStyle(color: _helpMuted, fontSize: 14),
                          ),
                          const SizedBox(height: 24),
                          if (compact)
                            Column(
                              children: [
                                _mainColumn(),
                                const SizedBox(height: 20),
                                _sideColumn(),
                              ],
                            )
                          else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: _mainColumn()),
                                const SizedBox(width: 40),
                                Expanded(flex: 3, child: _sideColumn()),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _mainColumn() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _primaryContact(),
      const SizedBox(height: 30),
      const Text(
        'Kontak darurat lainnya',
        style: TextStyle(
          color: _helpNavy,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, constraints) {
          final singleColumn = constraints.maxWidth < 580;
          final spacing = 20.0;
          final cardWidth = singleColumn
              ? constraints.maxWidth
              : (constraints.maxWidth - spacing) / 2;
          return Wrap(
            spacing: spacing,
            runSpacing: 14,
            children: [
              _contactCard(
                width: cardWidth,
                icon: Icons.local_fire_department_outlined,
                title: 'Damkar Kota Padang',
                description: 'Pemadam kebakaran dan penyelamatan',
                number: '0811 6606 113',
              ),
              _contactCard(
                width: cardWidth,
                icon: Icons.home_work_outlined,
                title: 'BPBD Sumatera Barat',
                description: 'Penanggulangan bencana provinsi',
                number: '(0751) 890721',
              ),
              _contactCard(
                width: cardWidth,
                icon: Icons.radar_outlined,
                title: 'Basarnas',
                description: 'Pencarian dan pertolongan',
                number: '115',
              ),
              _contactCard(
                width: cardWidth,
                icon: Icons.warning_amber_outlined,
                title: 'BNPB',
                description: 'Bisa lewat WhatsApp atau SMS jika sinyal buruk',
                number: '117',
              ),
              _contactCard(
                width: cardWidth,
                icon: Icons.medical_services_outlined,
                title: 'Ambulans',
                description: 'Layanan gawat darurat',
                number: '119',
              ),
              _poskoCard(cardWidth),
            ],
          );
        },
      ),
    ],
  );

  Widget _primaryContact() => Container(
    width: double.infinity,
    height: 132,
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
    decoration: BoxDecoration(
      color: const Color(0xFFE5F1FE),
      borderRadius: BorderRadius.circular(16),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 580;
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Nomor utama',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Padang Siap 112',
              style: TextStyle(
                color: _helpNavy,
                fontSize: 27,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Layanan darurat terpadu Kota Padang. Hubungi saat dalam bahaya.',
              style: TextStyle(color: _helpMuted, fontSize: 13),
            ),
          ],
        );
        final button = _phoneButton('Telepon 112', '112', primary: true);
        if (stacked) {
          return Row(
            children: [
              Expanded(child: text),
              const SizedBox(width: 12),
              button,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: text),
            const SizedBox(width: 20),
            button,
          ],
        );
      },
    ),
  );

  Widget _contactCard({
    required double width,
    required IconData icon,
    required String title,
    required String description,
    required String number,
  }) => Container(
    width: width,
    height: 131,
    padding: const EdgeInsets.fromLTRB(23, 13, 23, 10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _helpBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        Expanded(
          child: Row(
            children: [
              _contactIcon(icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _helpNavy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _helpMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 8, color: Color(0xFFE7EDF4)),
        Row(
          children: [
            Expanded(
              child: Text(
                number,
                style: const TextStyle(
                  color: _helpBlue,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _phoneButton('Telepon', number),
          ],
        ),
      ],
    ),
  );

  Widget _poskoCard(double width) => Container(
    width: width,
    height: 131,
    padding: const EdgeInsets.fromLTRB(23, 13, 23, 10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFB8CDE5)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        Expanded(
          child: Row(
            children: [
              _contactIcon(Icons.warning_amber_outlined, light: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Posko terdekat',
                            style: TextStyle(
                              color: _helpNavy,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF2DD),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Segera hadir',
                            style: TextStyle(
                              color: Color(0xFFB56300),
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Daftar posko dan rumah sakit di sekitar Anda.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _helpMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _contactIcon(IconData icon, {bool light = false}) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      color: light ? const Color(0xFFE5F0FD) : const Color(0xFF123E78),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: light ? _helpNavy : Colors.white, size: 29),
  );

  Widget _phoneButton(String label, String number, {bool primary = false}) =>
      FilledButton.icon(
        onPressed: () => _call(number),
        icon: const AppAssetIcon('common/phone', size: 15),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: primary ? Colors.red : const Color(0xFF123E78),
          foregroundColor: Colors.white,
          minimumSize: Size(primary ? 212 : 100, primary ? 56 : 36),
          padding: EdgeInsets.symmetric(horizontal: primary ? 24 : 15),
          shape: const StadiumBorder(),
          textStyle: TextStyle(
            fontSize: primary ? 16 : 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  Widget _sideColumn() => Column(
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(28, 24, 24, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _helpBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Saat menelepon',
              style: TextStyle(
                color: _helpNavy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 19),
            for (final text in [
              'Tetap tenang dan cari tempat yang aman.',
              'Sebutkan lokasi dan jumlah korban.',
              'Jangan tutup telepon sebelum diminta petugas.',
              'Aktifkan lokasi agar petugas mudah menemukan Anda.',
            ]) ...[_checkItem(text), const SizedBox(height: 17)],
          ],
        ),
      ),
      const SizedBox(height: 19),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(28, 32, 24, 32),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _helpBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lokasi Anda',
              style: TextStyle(
                color: _helpNavy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            const Row(
              children: [
                AppAssetIcon('common/location', size: 23),
                SizedBox(width: 10),
                Text(
                  'Padang, Sumatera Barat',
                  style: TextStyle(
                    color: _helpNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Sebutkan lokasi ini saat menelepon.',
              style: TextStyle(color: _helpMuted, fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(height: 19),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(28, 23, 24, 22),
        decoration: BoxDecoration(
          color: const Color(0xFF123E78),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sudah dalam kondisi aman?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Laporkan kondisi korban agar bantuan cepat sampai ke lokasi.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 17),
            FilledButton(
              onPressed: _openReport,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: _helpNavy,
                minimumSize: const Size(150, 40),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              child: const Text('Buat Laporan'),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _checkItem(String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(
          color: Color(0xFFE6F0FD),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: _helpBlue, size: 15),
      ),
      const SizedBox(width: 13),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(color: _helpNavy, fontSize: 13, height: 1.35),
        ),
      ),
    ],
  );
}
