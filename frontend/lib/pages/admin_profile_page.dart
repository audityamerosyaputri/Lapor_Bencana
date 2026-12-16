import 'package:flutter/material.dart';

import '../core/theme/admin_theme.dart';
import '../services/admin_api_client.dart';
import '../services/admin_auth_service.dart';
import '../services/admin_session.dart';
import '../widgets/admin_notification_bell.dart';
import '../widgets/admin_sidebar.dart';

class AdminProfilePage extends StatefulWidget {
  const AdminProfilePage({required this.session, super.key});

  final AdminSession session;

  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  final _authService = AdminAuthService();
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmation = true;

  @override
  void initState() {
    super.initState();
    final user = widget.session.user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  String? get _token => widget.session.token;

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    final token = _token;
    if (token == null) {
      _showMessage(
        'Sesi Admin tidak tersedia. Silakan login kembali.',
        error: true,
      );
      return;
    }
    setState(() => _savingProfile = true);
    try {
      final updatedUser = await _authService.updateProfile(
        token: token,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
      );
      await widget.session.updateUser(updatedUser);
      if (!mounted) return;
      _showMessage('Profil berhasil diperbarui.');
    } on Exception catch (error) {
      if (mounted) _showMessage(_messageFor(error), error: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _savePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    final token = _token;
    if (token == null) {
      _showMessage(
        'Sesi Admin tidak tersedia. Silakan login kembali.',
        error: true,
      );
      return;
    }
    setState(() => _savingPassword = true);
    try {
      await _authService.updatePassword(
        token: token,
        currentPassword: _currentPasswordController.text,
        password: _newPasswordController.text,
        passwordConfirmation: _confirmationController.text,
      );
      await widget.session.signOut();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diubah. Silakan login kembali.'),
        ),
      );
    } on Exception catch (error) {
      if (mounted) _showMessage(_messageFor(error), error: true);
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  String _messageFor(Exception error) {
    if (error is AdminApiException) return error.message;
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? const Color(0xFFB42318) : null,
      ),
    );
  }

  Future<void> _logout() async {
    await widget.session.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactSidebar = constraints.maxWidth < 1120;
        return Scaffold(
          body: Row(
            children: [
              AdminSidebar(
                compact: compactSidebar,
                selectedItem: 'profile',
                onLogout: _logout,
              ),
              Expanded(
                child: Column(
                  children: [
                    _ProfileTopBar(session: widget.session, onLogout: _logout),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1050),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Profil Admin',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Kelola informasi akun dan keamanan Anda.',
                                  style: TextStyle(color: Color(0xFF667085)),
                                ),
                                const SizedBox(height: 24),
                                LayoutBuilder(
                                  builder: (context, innerConstraints) {
                                    if (innerConstraints.maxWidth < 760) {
                                      return Column(
                                        children: [
                                          _profileCard(),
                                          const SizedBox(height: 20),
                                          _passwordCard(),
                                        ],
                                      );
                                    }
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: _profileCard()),
                                        const SizedBox(width: 20),
                                        Expanded(child: _passwordCard()),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _profileCard() => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _profileFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CardHeading(
              icon: Icons.person_outline,
              title: 'Edit Profil',
              subtitle: 'Perbarui informasi akun Admin.',
            ),
            const SizedBox(height: 24),
            _textField(
              controller: _nameController,
              label: 'Nama',
              icon: Icons.badge_outlined,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama wajib diisi.'
                  : value.trim().length > 255
                  ? 'Nama maksimal 255 karakter.'
                  : null,
            ),
            const SizedBox(height: 16),
            _textField(
              controller: _emailController,
              label: 'Email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Email wajib diisi.';
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                  return 'Masukkan format email yang valid.';
                }
                if (email.length > 255) return 'Email maksimal 255 karakter.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _textField(
              controller: _phoneController,
              label: 'Nomor Telepon',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (value) {
                final phone = value?.trim() ?? '';
                if (phone.isEmpty) return 'Nomor telepon wajib diisi.';
                if (phone.length > 30) {
                  return 'Nomor telepon maksimal 30 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _savingProfile ? null : _saveProfile,
                icon: _savingProfile
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(_savingProfile ? 'Menyimpan...' : 'Simpan Profil'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _passwordCard() => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CardHeading(
              icon: Icons.lock_outline,
              title: 'Ubah Password',
              subtitle:
                  'Anda akan diminta login kembali setelah password berubah.',
            ),
            const SizedBox(height: 24),
            _textField(
              controller: _currentPasswordController,
              label: 'Password Lama',
              icon: Icons.lock_outline,
              obscureText: _obscureCurrentPassword,
              suffix: _visibilityButton(
                _obscureCurrentPassword,
                () => setState(
                  () => _obscureCurrentPassword = !_obscureCurrentPassword,
                ),
              ),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Password lama wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 16),
            _textField(
              controller: _newPasswordController,
              label: 'Password Baru',
              icon: Icons.password_outlined,
              obscureText: _obscureNewPassword,
              suffix: _visibilityButton(
                _obscureNewPassword,
                () =>
                    setState(() => _obscureNewPassword = !_obscureNewPassword),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password baru wajib diisi.';
                }
                if (value.length < 8) return 'Password minimal 8 karakter.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _textField(
              controller: _confirmationController,
              label: 'Konfirmasi Password Baru',
              icon: Icons.password_outlined,
              obscureText: _obscureConfirmation,
              suffix: _visibilityButton(
                _obscureConfirmation,
                () => setState(
                  () => _obscureConfirmation = !_obscureConfirmation,
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Konfirmasi password wajib diisi.';
                }
                if (value != _newPasswordController.text) {
                  return 'Konfirmasi password tidak sama.';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB42318),
                ),
                onPressed: _savingPassword ? null : _savePassword,
                icon: _savingPassword
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.lock_reset_outlined, size: 18),
                label: Text(_savingPassword ? 'Memproses...' : 'Ubah Password'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
  }) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    obscureText: obscureText,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19),
      suffixIcon: suffix,
    ),
  );

  Widget _visibilityButton(bool obscured, VoidCallback onPressed) => IconButton(
    tooltip: obscured ? 'Tampilkan password' : 'Sembunyikan password',
    onPressed: onPressed,
    icon: Icon(
      obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
    ),
  );
}

class _CardHeading extends StatelessWidget {
  const _CardHeading({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFFEAF3FB),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AdminTheme.primary),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ProfileTopBar extends StatelessWidget {
  const _ProfileTopBar({required this.session, required this.onLogout});

  final AdminSession session;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final user = session.user;
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE6EAF0))),
      ),
      child: Row(
        children: [
          Text('Profil Admin', style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          if (user != null) ...[
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFEAF3FB),
              child: Text(
                user.name.isEmpty ? 'A' : user.name[0].toUpperCase(),
                style: const TextStyle(
                  color: AdminTheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF667085),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
          ],
          AdminNotificationBell(session: session),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Logout',
            onPressed: onLogout,
            icon: const Icon(Icons.logout, size: 20),
          ),
        ],
      ),
    );
  }
}
