import 'package:flutter/material.dart';

import 'auth_state.dart';
import 'pending_route.dart';

const _loginBlue = Color(0xFF1967C5);
const _loginNavy = Color(0xFF1B2B44);
const _loginMuted = Color(0xFF69778C);
const _loginPaleBlue = Color(0xFFE6F1FD);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identityController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = true;
  bool _hidePassword = true;
  bool _registrationNoticeShown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isRegistrationSuccess =
        ModalRoute.of(context)?.settings.arguments == 'registration_success';
    if (_registrationNoticeShown || !isRegistrationSuccess) return;
    _registrationNoticeShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registrasi berhasil. Silakan masuk.')),
      );
    });
  }

  @override
  void dispose() {
    _identityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await AuthState.instance.login(
        login: _identityController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (AuthState.instance.user?.roleSlug != 'masyarakat') {
        await AuthState.instance.logout();
        if (mounted) {
          _showMessage('Akun admin hanya dapat digunakan pada aplikasi admin.');
        }
        return;
      }
      final pending = ModalRoute.of(context)?.settings.arguments;
      final target = pending is PendingRoute ? pending : null;
      Navigator.of(context).pushNamedAndRemoveUntil(
        target?.name ?? '/home', (route) => false,
        arguments: target?.arguments,
      );
    } on AuthException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Tidak dapat terhubung ke server. Periksa koneksi dan server.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;
        final pageHeight = constraints.maxHeight < 820
            ? 820.0
            : constraints.maxHeight;
        return SingleChildScrollView(
          child: compact
              ? Column(
                  children: [
                    _brandPanel(compact: true),
                    Container(
                      color: Colors.white,
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 38,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 580),
                          child: _loginForm(),
                        ),
                      ),
                    ),
                  ],
                )
              : SizedBox(
                  height: pageHeight,
                  child: Row(
                    children: [
                      Expanded(flex: 43, child: _brandPanel(compact: false)),
                      Expanded(
                        flex: 57,
                        child: Container(
                          color: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 60),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 580),
                              child: _loginForm(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    ),
  );

  Widget _brandPanel({required bool compact}) => Container(
    width: double.infinity,
    color: _loginPaleBlue,
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 24 : 48,
      vertical: compact ? 42 : 30,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Transform.translate(
          offset: Offset(0, compact ? 0 : 100),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: compact ? 32 : 36,
                backgroundColor: const Color(0xFFD2E4F5),
                child: ClipOval(
                  child: Image.asset(
                    'assets/lapor_bencana_logo.png',
                    width: compact ? 58 : 66,
                    height: compact ? 58 : 66,
                    fit: BoxFit.cover,
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Lapor Bencana',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _loginBlue,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bersama Melindungi Korban Bencana',
                textAlign: TextAlign.center,
                style: TextStyle(color: _loginMuted, fontSize: 16),
              ),
              SizedBox(height: compact ? 28 : 42),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: compact ? 360 : 390,
                    maxHeight: compact ? 250 : 295,
                  ),
                  child: AspectRatio(
                    aspectRatio: 1.31,
                    child: Image.asset(
                      'assets/landing_home_hero.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  '"Laporan Anda membantu tim penyelamat\nbertindak lebih cepat."',
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    color: _loginMuted,
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _loginForm() => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Masuk ke Akun Anda',
          style: TextStyle(
            color: _loginNavy,
            fontSize: 29,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Laporkan korban bencana dengan cepat dan\nmudah',
          style: TextStyle(color: _loginMuted, fontSize: 15, height: 1.45),
        ),
        const SizedBox(height: 32),
        const Text(
          'Email atau Username',
          style: TextStyle(
            color: _loginNavy,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _identityController,
          keyboardType: TextInputType.emailAddress,
          decoration: _inputDecoration(
            hint: 'Masukkan email atau username',
            icon: Icons.mail_outline,
          ),
          validator: _validateIdentity,
        ),
        const SizedBox(height: 20),
        const Text(
          'Password',
          style: TextStyle(
            color: _loginNavy,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _passwordController,
          obscureText: _hidePassword,
          decoration: _inputDecoration(
            hint: 'Masukkan password',
            icon: Icons.lock_outline,
            suffix: IconButton(
              tooltip: _hidePassword
                  ? 'Tampilkan password'
                  : 'Sembunyikan password',
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: _loginMuted,
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Password wajib diisi';
            if (value.length < 8) return 'Password minimal 8 karakter';
            return null;
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              width: 24,
              height: 32,
              child: Checkbox(
                value: _rememberMe,
                onChanged: (value) =>
                    setState(() => _rememberMe = value ?? false),
                activeColor: _loginNavy,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Ingat saya',
              style: TextStyle(color: _loginNavy, fontSize: 14),
            ),
            const Spacer(),
            TextButton(
              onPressed: () =>
                  _showMessage('Fitur lupa password belum tersedia.'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFFF8200),
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Lupa password?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: _loginBlue,
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Masuk',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 34),
        Row(
          children: [
            const Expanded(child: Divider(color: Color(0xFFE0E6ED))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('atau', style: const TextStyle(color: _loginMuted)),
            ),
            const Expanded(child: Divider(color: Color(0xFFE0E6ED))),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: OutlinedButton(
            onPressed: () =>
                _showMessage('Masuk dengan Google belum tersedia.'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _loginNavy,
              side: const BorderSide(color: Color(0xFFD1DCE8)),
              shape: const StadiumBorder(),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'G',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Masuk dengan Google',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 38),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Belum punya akun? ',
                style: TextStyle(color: _loginMuted, fontSize: 15),
              ),
              TextButton(
                onPressed: () {
                  final pending = ModalRoute.of(context)?.settings.arguments;
                  Navigator.of(context).pushNamed(
                    '/registration',
                    arguments: pending is PendingRoute ? pending : null,
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFFF8200),
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Daftar',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  String? _validateIdentity(String? value) {
    final identity = value?.trim() ?? '';
    if (identity.isEmpty) return 'Email atau Username wajib diisi';
    if (identity.contains('@')) {
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(identity)) {
        return 'Masukkan alamat email yang valid';
      }
      return null;
    }
    final digits = identity.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 9) return null;
    if (!RegExp(r'^[A-Za-z0-9_.-]{3,}$').hasMatch(identity)) {
      return 'Masukkan email atau username yang valid';
    }
    return null;
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF91A2BA), fontSize: 15),
    prefixIcon: Icon(icon, color: _loginBlue, size: 25),
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: Color(0xFFD2DDE9)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: Color(0xFFD2DDE9)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: _loginBlue, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: Colors.redAccent),
    ),
    filled: true,
    fillColor: Colors.white,
  );
}
