import 'package:flutter/material.dart';

import 'home_page.dart' show HomeFooterScrollView;

import 'site_help_page.dart';
import 'site_profile_page.dart';

/// Lightweight destinations for menu items whose full feature is not connected.
class SiteInfoPage extends StatelessWidget {
  const SiteInfoPage({
    required this.title,
    required this.activeMenu,
    super.key,
  });

  final String title;
  final String activeMenu;

  @override
  Widget build(BuildContext context) =>
      activeMenu == 'Bantuan' ? const HelpPage() : const ProfilePage();
}

class SiteLegalPage extends StatelessWidget {
  const SiteLegalPage({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F6FA),
    appBar: AppBar(
      title: Text(title),
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF17385D),
    ),
    body: HomeFooterScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDCE5EF)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF17385D),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Informasi ini merupakan halaman frontend sementara. '
                  'Kebijakan dan ketentuan resmi akan ditampilkan setelah '
                  'materinya ditetapkan.',
                  style: TextStyle(color: Color(0xFF4D5D72), height: 1.6),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
