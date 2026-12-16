import 'package:flutter/material.dart';

import 'auth_state.dart';
import 'login_page.dart';
import 'pending_route.dart';

const _blue = Color(0xFF1967C5);
const _navy = Color(0xFF1B2B44);
const _muted = Color(0xFF69778C);
const _pageBlue = Color(0xFFE6F1FD);

typedef RegistrationSubmitter = Future<void> Function(RegistrationData data);

@immutable
class RegistrationData {
  const RegistrationData({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.passwordConfirmation,
  });

  final String fullName;
  final String email;
  final String phone;
  final String password;
  final String passwordConfirmation;
}

class RegistrationException implements Exception {
  const RegistrationException(this.message);

  final String message;
}

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({this.submitRegistration, super.key});

  final RegistrationSubmitter? submitRegistration;

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _acceptedTerms = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan setujui syarat dan kebijakan.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final data = RegistrationData(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmPasswordController.text,
      );
      final submitRegistration = widget.submitRegistration;
      if (submitRegistration != null) {
        await submitRegistration(data);
      } else {
        await _registerWithApi(data);
      }
      if (!mounted) return;
      if (AuthState.instance.isLoggedIn &&
          AuthState.instance.user?.roleSlug == 'masyarakat') {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/home', (route) => false);
      } else {
        final pending = ModalRoute.of(context)?.settings.arguments;
        Navigator.of(context).pushReplacementNamed(
          '/login',
          arguments: pending is PendingRoute ? pending : 'registration_success',
        );
      }
    } on RegistrationException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Registrasi gagal. Periksa koneksi lalu coba lagi.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _registerWithApi(RegistrationData data) async {
    try {
      await AuthState.instance.register(
        name: data.fullName,
        email: data.email,
        phone: data.phone,
        password: data.password,
        confirmation: data.passwordConfirmation,
      );
    } on AuthException catch (error) {
      throw RegistrationException(error.message);
    } catch (_) {
      throw const RegistrationException(
        'Tidak dapat terhubung ke server. Periksa koneksi dan server.',
      );
    }
  }

  void _openLogin() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LoginPage()));
  }

  void _openHome() {
    Navigator.of(context).pushNamed('/home');
  }

  void _returnToLanding() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _menuSelected(String label) {
    if (label == 'Beranda') {
      _openHome();
    } else if (label == 'Masuk') {
      _openLogin();
    } else if (label == 'Daftar') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anda sedang berada di halaman Daftar.')),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Halaman $label belum tersedia.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < 1050;
        return SingleChildScrollView(
          child: Column(
            children: [
              _navbar(mobile),
              Container(
                width: double.infinity,
                color: _pageBlue,
                padding: EdgeInsets.symmetric(
                  horizontal: mobile ? 22 : 70,
                  vertical: mobile ? 32 : 40,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: mobile
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _intro(),
                              const SizedBox(height: 32),
                              _formCard(),
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: _intro()),
                              const SizedBox(width: 64),
                              SizedBox(width: 490, child: _formCard()),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _navbar(bool mobile) => Container(
    color: Colors.white,
    padding: EdgeInsets.symmetric(horizontal: mobile ? 20 : 38, vertical: 14),
    child: Row(
      children: [
        GestureDetector(
          onTap: _returnToLanding,
          child: Image.asset(
            'assets/lapor_bencana_logo.png',
            width: 215,
            height: 43,
            fit: BoxFit.contain,
          ),
        ),
        const Spacer(),
        if (!mobile) ...[
          for (final label in [
            'Beranda',
            'Peta Bencana',
            'Riwayat',
            'Bantuan',
            'Profil',
          ])
            TextButton(
              onPressed: () => _menuSelected(label),
              child: Text(label, style: const TextStyle(color: _navy)),
            ),
          const SizedBox(width: 28),
          OutlinedButton(
            onPressed: _openLogin,
            style: OutlinedButton.styleFrom(
              foregroundColor: _navy,
              side: const BorderSide(color: _blue),
              shape: const StadiumBorder(),
            ),
            child: const Text('Masuk'),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: () => _menuSelected('Daftar'),
            style: FilledButton.styleFrom(
              backgroundColor: _blue,
              shape: const StadiumBorder(),
            ),
            child: const Text('Daftar'),
          ),
        ] else
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: _navy),
            onSelected: _menuSelected,
            itemBuilder: (context) => [
              for (final label in [
                'Beranda',
                'Peta Bencana',
                'Riwayat',
                'Bantuan',
                'Profil',
                'Masuk',
                'Daftar',
              ])
                PopupMenuItem(value: label, child: Text(label)),
            ],
          ),
      ],
    ),
  );

  Widget _intro() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFF073C78),
          borderRadius: BorderRadius.circular(30),
        ),
        child: const Text(
          '●  Gabung Sekarang',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const SizedBox(height: 26),
      Text(
        'Buat Akun,\nMulai Peduli',
        style: TextStyle(
          color: _blue,
          fontSize: MediaQuery.sizeOf(context).width < 500 ? 42 : 50,
          height: 1.22,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 20),
      const Text(
        'Daftar untuk melaporkan kondisi bencana,\nmemantau peta, dan membantu korban\nsecara cepat dan real-time.',
        style: TextStyle(color: _navy, height: 1.65, fontSize: 16),
      ),
      const SizedBox(height: 28),
      for (final benefit in [
        'Pelaporan cepat dari mana saja',
        'Pantau peta bencana real-time',
        'Bantuan tersalur tepat sasaran',
      ]) ...[
        Row(
          children: [
            const CircleAvatar(
              radius: 21,
              backgroundColor: Color(0xFF073C78),
              child: Icon(Icons.check, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                benefit,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
      ],
    ],
  );

  Widget _formCard() => Container(
    padding: const EdgeInsets.all(38),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFDCE7F3)),
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar Akun',
            style: TextStyle(
              color: _blue,
              fontSize: 29,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Isi data di bawah untuk membuat akun baru.',
            style: TextStyle(color: _muted, fontSize: 14),
          ),
          const SizedBox(height: 32),
          _field(
            label: 'Nama Lengkap',
            hint: 'Masukkan nama lengkap',
            controller: _nameController,
          ),
          _field(
            label: 'Email',
            hint: 'nama@email.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email wajib diisi';
              }
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(value.trim())) {
                return 'Masukkan alamat email yang valid';
              }
              return null;
            },
          ),
          _field(
            label: 'Nomor HP',
            hint: '08xxxxxxxxxx',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            validator: (value) {
              final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
              if (digits.isEmpty) return 'Nomor HP wajib diisi';
              if (digits.length < 9) return 'Nomor HP terlalu pendek';
              return null;
            },
          ),
          _field(
            label: 'Kata Sandi',
            hint: 'Minimal 8 karakter',
            controller: _passwordController,
            obscureText: _obscurePassword,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Kata sandi wajib diisi';
              }
              if (value.length < 8) return 'Gunakan minimal 8 karakter';
              return null;
            },
            suffix: IconButton(
              onPressed: () => setState(() {
                _obscurePassword = !_obscurePassword;
              }),
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                size: 19,
                color: _muted,
              ),
            ),
          ),
          _field(
            label: 'Konfirmasi Kata Sandi',
            hint: 'Ulangi kata sandi',
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Konfirmasi kata sandi wajib diisi';
              }
              if (value != _passwordController.text) {
                return 'Kata sandi belum sama';
              }
              return null;
            },
            suffix: IconButton(
              onPressed: () => setState(() {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              }),
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_off
                    : Icons.visibility,
                size: 19,
                color: _muted,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                value: _acceptedTerms,
                onChanged: (value) =>
                    setState(() => _acceptedTerms = value ?? false),
                visualDensity: VisualDensity.compact,
                side: const BorderSide(color: _blue, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Expanded(
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(color: _muted, fontSize: 13),
                    children: [
                      TextSpan(text: 'Saya menyetujui '),
                      TextSpan(
                        text: 'Syarat Layanan',
                        style: TextStyle(
                          color: _blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(text: ' dan '),
                      TextSpan(
                        text: 'Kebijakan Privasi',
                        style: TextStyle(
                          color: _blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                shape: const StadiumBorder(),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 21,
                      height: 21,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Daftar',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Sudah punya akun? ',
                  style: TextStyle(color: _muted, fontSize: 14),
                ),
                TextButton(
                  onPressed: _openLogin,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Masuk',
                    style: TextStyle(
                      color: _blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _navy,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator:
              validator ??
              (value) => value == null || value.trim().isEmpty
                  ? '$label wajib diisi'
                  : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF91A2BA)),
            filled: true,
            isDense: true,
            fillColor: const Color(0xFFF7F9FC),
            constraints: const BoxConstraints(minHeight: 48),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 12,
            ),
            suffixIcon: suffix,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFD7E2F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFD7E2F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _blue, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
      ],
    ),
  );
}
