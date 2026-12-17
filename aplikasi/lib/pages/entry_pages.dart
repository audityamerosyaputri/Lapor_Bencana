part of '../main.dart';

// SPLASH PAGE: halaman pembuka sebelum onboarding.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key, required this.session});

  final AuthSession session;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFFF5F7FA),
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFFF5F7FA),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;

              return Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: constraints.maxHeight * 0.4,
                    child: Image.asset(
                      'assets/images/splash_flood.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                  Column(
                    children: [
                      Expanded(
                        flex: 6,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            children: [
                              const Spacer(flex: 2),
                              Image.asset(
                                'assets/images/splash_logo.png',
                                width: compact ? 126 : 154,
                                height: compact ? 126 : 154,
                                fit: BoxFit.contain,
                              ),
                              SizedBox(height: compact ? 10 : 14),
                              Text(
                                'Lapor Bencana',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: compact ? 30 : 34,
                                  height: 1.08,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: const Color(0xFF1766B8),
                                ),
                              ),
                              SizedBox(height: compact ? 8 : 12),
                              Text(
                                'Bersama Melindungi\nKorban Bencana',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: compact ? 15 : 16,
                                  height: 1.2,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF064A9A),
                                ),
                              ),
                              const Spacer(flex: 3),
                            ],
                          ),
                        ),
                      ),
                      const Expanded(flex: 4, child: SizedBox.expand()),
                    ],
                  ),
                  Positioned(
                    left: 28,
                    right: 28,
                    bottom: compact ? 16 : 24,
                    child: SizedBox(
                      height: 54,
                      child: FilledButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OnboardingPage(session: session),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1766B8),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Mulai',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// Pilihan akun yang ditampilkan setelah onboarding.
class EntryChoicePage extends StatelessWidget {
  const EntryChoicePage({super.key, required this.session});

  final AuthSession session;

  void _openRegister(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RegisterPage(session: session)),
    );
  }

  void _openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AuthPage(session: session)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 23),
              child: Column(
                children: [
                  SizedBox(height: compact ? 55 : 92),
                  Image.asset(
                    'assets/images/splash_logo.png',
                    width: compact ? 154 : 178,
                    height: compact ? 154 : 178,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Lapor Bencana',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 34,
                      height: 1.08,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: Color(0xFF1766B8),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Bersama Melindungi\nKorban Bencana',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF064A9A),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: FilledButton(
                      onPressed: () => _openRegister(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1766B8),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Daftar',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 23),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: OutlinedButton(
                      onPressed: () => _openLogin(context),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFDDEAF8),
                        foregroundColor: const Color(0xFF1766B8),
                        side: const BorderSide(
                          color: Color(0xFF1766B8),
                          width: 1,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Masuk',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 20 : 30),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.session});

  final AuthSession session;
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final controller = PageController();
  int index = 0;
  final data = const [
    [
      'assets/images/onboarding_1.png',
      'Halo, Selamat Datang!',
      'Lapor Bencana merupakan aplikasi yang menyediakan sarana pelaporan dengan cepat, aman, dan mudah.',
    ],
    [
      'assets/images/onboarding_2.png',
      'Mau lebih aman saat\nsituasi darurat?',
      'Gunakan aplikasi ini untuk menyampaikan informasi keadaan darurat.',
    ],
    [
      'assets/images/onboarding_3.png',
      'Kamu bingung mau\nhubungi siapa?',
      'Lapor Bencana membantu menghubungkan informasi kejadian dengan petugas terkait.',
    ],
  ];
  void finish() => Navigator.pushReplacement(
    context,
    MaterialPageRoute(builder: (_) => EntryChoicePage(session: widget.session)),
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () {
                if (index > 0) {
                  controller.previousPage(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.ease,
                  );
                } else {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.arrow_back, size: 27),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: controller,
              itemCount: data.length,
              onPageChanged: (v) => setState(() => index = v),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    Expanded(
                      child: Image.asset(data[i][0], fit: BoxFit.contain),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      data[i][1],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF172238),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      data[i][2],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 35),
                  ],
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(6),
                width: index == i ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: index == i ? blue : line,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 0),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () {
                  if (index < 2) {
                    controller.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.ease,
                    );
                  } else {
                    finish();
                  }
                },
                child: Text(
                  index == 2 ? 'Mulai' : 'Selanjutnya',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
          TextButton(onPressed: finish, child: const Text('Lewati')),
          const SizedBox(height: 18),
        ],
      ),
    ),
  );
}

// ===============================
// LOGIN PAGE
// ===============================

enum _LoginMode { day, night }

const _LoginMode? _loginModeOverride = null;

class _LoginPalette {
  const _LoginPalette({
    required this.isNight,
    required this.skyTop,
    required this.skyBottom,
    required this.panelTop,
    required this.panelBottom,
    required this.title,
    required this.subtitle,
    required this.label,
    required this.inputFill,
    required this.inputBorder,
    required this.inputText,
    required this.hint,
    required this.action,
    required this.error,
    required this.googleText,
    required this.footer,
    required this.divider,
  });

  final bool isNight;
  final Color skyTop, skyBottom, panelTop, panelBottom, title, subtitle;
  final Color label, inputFill, inputBorder, inputText, hint, action;
  final Color error, googleText, footer, divider;

  static const day = _LoginPalette(
    isNight: false,
    skyTop: Color(0xFF7DB9F0),
    skyBottom: Color(0xFFCFE6FA),
    panelTop: Color(0xFFF4F9FE),
    panelBottom: Color(0xFFDCEBF8),
    title: Color(0xFF0B4A9E),
    subtitle: Color(0xFF4F6D8F),
    label: Color(0xFF0B2F66),
    inputFill: Color(0xEFFFFFFF),
    inputBorder: Color(0xFFB9D8F3),
    inputText: Color(0xFF183E69),
    hint: Color(0xFF7C93AE),
    action: Color(0xFF1565D8),
    error: Color(0xFF9D1C1C),
    googleText: Color(0xFF0B2F66),
    footer: Color(0xFF4F6D8F),
    divider: Color(0xFFB9D8F3),
  );
  static const night = _LoginPalette(
    isNight: true,
    skyTop: Color(0xFF2F5FA8),
    skyBottom: Color(0xFF8CCBEF),
    panelTop: Color(0xFF3B5998),
    panelBottom: Color(0xFF1B3A75),
    title: Color(0xFF0B2F66),
    subtitle: Color(0xFF1E3F73),
    label: Colors.white,
    inputFill: Color(0x26FFFFFF),
    inputBorder: Color(0x4DFFFFFF),
    inputText: Colors.white,
    hint: Color(0xFFBED6F5),
    action: Color(0xFF7DB7FF),
    error: Color(0xFFFFB4C0),
    googleText: Colors.white,
    footer: Colors.white,
    divider: Color(0x66FFFFFF),
  );

  static _LoginPalette current() {
    final mode =
        _loginModeOverride ??
        ((DateTime.now().hour >= 6 && DateTime.now().hour < 18)
            ? _LoginMode.day
            : _LoginMode.night);
    return mode == _LoginMode.day ? day : night;
  }
}

class _LoginLandscapePainter extends CustomPainter {
  const _LoginLandscapePainter(this.palette);
  final _LoginPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.skyTop, palette.skyBottom],
        ).createShader(rect),
    );
    final night = palette.isNight;
    final sun = Paint()
      ..color = night ? const Color(0xFFFFD987) : const Color(0xFFFFF3C4);
    canvas.drawCircle(Offset(size.width * .82, size.height * .2), 27, sun);
    final cloudPaint = Paint()
      ..color = night
          ? const Color(0xFFD8ECF8).withValues(alpha: .72)
          : Colors.white.withValues(alpha: .9);
    for (final x in [-12.0, size.width - 82]) {
      canvas.drawCircle(Offset(x + 26, size.height * .34), 31, cloudPaint);
      canvas.drawCircle(Offset(x + 54, size.height * .32), 39, cloudPaint);
      canvas.drawCircle(Offset(x + 82, size.height * .36), 29, cloudPaint);
    }
    final mountain = Paint()
      ..color = night ? const Color(0xFF37699F) : const Color(0xFF8FC0E3);
    final path = Path()
      ..moveTo(0, size.height * .64)
      ..lineTo(size.width * .17, size.height * .43)
      ..lineTo(size.width * .34, size.height * .64)
      ..lineTo(size.width * .53, size.height * .47)
      ..lineTo(size.width * .76, size.height * .66)
      ..lineTo(size.width, size.height * .43)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, mountain);
    final foreground = Paint()
      ..color = night ? const Color(0xFF183A6B) : const Color(0xFF6FAE7A);
    final hill = Path()
      ..moveTo(0, size.height * .78)
      ..quadraticBezierTo(
        size.width * .28,
        size.height * .62,
        size.width * .55,
        size.height * .79,
      )
      ..quadraticBezierTo(
        size.width * .8,
        size.height * .65,
        size.width,
        size.height * .76,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hill, foreground);
    final lake = Paint()
      ..color = night ? const Color(0xFF548AB5) : const Color(0xFF9CD9E8);
    canvas.drawOval(
      Rect.fromLTWH(
        size.width * .22,
        size.height * .78,
        size.width * .48,
        size.height * .09,
      ),
      lake,
    );
    final house = Paint()
      ..color = night ? const Color(0xFF304B70) : const Color(0xFFE6C99C);
    for (final x in [size.width * .68, size.width * .82]) {
      canvas.drawRect(Rect.fromLTWH(x, size.height * .68, 39, 31), house);
      final roof = Path()
        ..moveTo(x - 5, size.height * .69)
        ..lineTo(x + 19, size.height * .64)
        ..lineTo(x + 44, size.height * .69)
        ..close();
      canvas.drawPath(
        roof,
        Paint()
          ..color = night ? const Color(0xFF263E67) : const Color(0xFF557EA7),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 8, size.height * .74, 7, 10),
        Paint()
          ..color = night ? const Color(0xFFFFD676) : const Color(0xFFB8DBF3),
      );
    }
    final tower = Paint()
      ..color = night ? const Color(0xFF244C7A) : const Color(0xFF527FA8)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final tx = size.width * .9;
    canvas.drawLine(
      Offset(tx, size.height * .69),
      Offset(tx + 12, size.height * .45),
      tower,
    );
    canvas.drawLine(
      Offset(tx + 24, size.height * .69),
      Offset(tx + 12, size.height * .45),
      tower,
    );
    canvas.drawLine(
      Offset(tx + 5, size.height * .59),
      Offset(tx + 19, size.height * .59),
      tower,
    );
    if (night) {
      final star = Paint()..color = Colors.white.withValues(alpha: .85);
      for (var i = 0; i < 14; i++) {
        final x = (i * 71.0 + 23) % size.width;
        final y = (i * 29.0 + 16) % (size.height * .32);
        canvas.drawCircle(Offset(x, y), 1.2, star);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LoginLandscapePainter oldDelegate) =>
      oldDelegate.palette != palette;
}

class _LoginPanelClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 34)
    ..quadraticBezierTo(size.width * .25, 0, size.width * .5, 24)
    ..quadraticBezierTo(size.width * .78, 48, size.width, 18)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.session});

  final AuthSession session;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _loginPalette = _LoginPalette.current();
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _rememberMe = true;
  bool _isLoading = false;
  String? _generalError;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearServerError(String field) {
    if (!_fieldErrors.containsKey(field) && _generalError == null) return;
    setState(() {
      _fieldErrors.remove(field);
      _generalError = null;
    });
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _generalError = null;
      _fieldErrors = {};
    });
    try {
      await widget.session.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _generalError = error.message;
          _fieldErrors = error.fieldErrors;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFFF7F8FA),
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFFF7F8FA),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        // Satu warna solid dari atas sampai bawah, tanpa bidang warna terpotong.
        backgroundColor: _loginPalette.panelBottom,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(26, 8, 26, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 300,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CustomPaint(
                              painter: _LoginLandscapePainter(_loginPalette),
                            ),
                            Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/images/splash_logo.png',
                                    height: 94,
                                  ),
                                  Text(
                                    'Lapor Bencana',
                                    style: TextStyle(
                                      fontSize: 29,
                                      fontWeight: FontWeight.w800,
                                      color: _loginPalette.title,
                                    ),
                                  ),
                                  Text(
                                    'Laporkan korban bencana dengan cepat dan mudah',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: _loginPalette.subtitle,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_generalError != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          _generalError!,
                          style: TextStyle(color: _loginPalette.error),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 18),
                      _AuthInput(
                        label: 'Email',
                        hint: 'Masukkan email',
                        icon: Icons.mail_outline_rounded,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Email wajib diisi';
                          }
                          return null;
                        },
                        serverError: _fieldErrors['email'],
                        onChanged: (_) => _clearServerError('email'),
                        palette: _loginPalette,
                      ),
                      const SizedBox(height: 23),
                      _AuthInput(
                        label: 'Password',
                        hint: 'Masukkan password',
                        icon: Icons.lock_outline_rounded,
                        controller: _passwordController,
                        isPassword: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi';
                          }
                          if (value.length < 8) {
                            return 'Password minimal 8 karakter';
                          }
                          return null;
                        },
                        serverError: _fieldErrors['password'],
                        onChanged: (_) => _clearServerError('password'),
                        palette: _loginPalette,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Checkbox(
                            value: _rememberMe,
                            activeColor: const Color(0xFF1476D4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: (value) {
                              setState(() {
                                _rememberMe = value ?? false;
                              });
                            },
                          ),
                          Text(
                            'Ingat saya',
                            style: TextStyle(
                              fontSize: 14,
                              color: _loginPalette.label,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              _message(
                                context,
                                'Lupa Password',
                                'Fitur pemulihan password belum dihubungkan.',
                              );
                            },
                            child: Text(
                              'Lupa password?',
                              style: TextStyle(
                                color: _loginPalette.action,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      SizedBox(
                        height: 58,
                        child: FilledButton(
                          onPressed: _isLoading ? null : _login,
                          style: FilledButton.styleFrom(
                            backgroundColor: _loginPalette.isNight
                                ? const Color(0xFF347DDB)
                                : const Color(0xFF318FF3),
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shadowColor: const Color(0xFF1475D1)
                                .withValues(alpha: .25),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(32),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Masuk',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: _loginPalette.divider,
                              thickness: 1.2,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 18),
                            child: Text(
                              'atau',
                              style: TextStyle(
                                color: _loginPalette.footer,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const Expanded(
                            child: Divider(
                              color: Color(0xFFCAD8E8),
                              thickness: 1.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 23),
                      SizedBox(
                        height: 58,
                        child: OutlinedButton(
                          onPressed: () {
                            _message(
                              context,
                              'Masuk dengan Google',
                              'Fitur masuk menggunakan Google belum dihubungkan.',
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _loginPalette.isNight
                                ? Colors.transparent
                                : Colors.white.withValues(alpha: .86),
                            foregroundColor: _loginPalette.googleText,
                            side: BorderSide(
                              color: _loginPalette.inputBorder,
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/images/google_g_logo.png',
                                width: 24,
                                height: 24,
                                fit: BoxFit.contain,
                              ),
                              SizedBox(width: 13),
                              Text(
                                'Masuk dengan Google',
                                style: TextStyle(
                                  color: _loginPalette.googleText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 38),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Belum punya akun?',
                            style: TextStyle(
                              color: _loginPalette.footer,
                              fontSize: 15,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RegisterPage(
                                    session: widget.session,
                                    onRegistered: (email) {
                                      if (!mounted) return;
                                      _formKey.currentState?.reset();
                                      setState(() {
                                        _emailController.text = email;
                                        _passwordController.clear();
                                        _generalError = null;
                                        _fieldErrors = {};
                                      });
                                    },
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              'Daftar',
                              style: TextStyle(
                                color: _loginPalette.action,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                decoration: TextDecoration.underline,
                                decorationColor: _loginPalette.action,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ===============================
// REGISTER PAGE
// ===============================

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.session, this.onRegistered});
  final ValueChanged<String>? onRegistered;

  final AuthSession session;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _agree = true;
  bool _isLoading = false;
  String? _generalError;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearServerError(String field) {
    if (!_fieldErrors.containsKey(field) && _generalError == null) return;
    setState(() {
      _fieldErrors.remove(field);
      _generalError = null;
    });
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agree) {
      _message(
        context,
        'Persetujuan diperlukan',
        'Silakan setujui kebijakan aplikasi terlebih dahulu.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _generalError = null;
      _fieldErrors = {};
    });
    try {
      await widget.session.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmPasswordController.text,
      );
      if (!mounted) return;
      final email = _emailController.text.trim();
      widget.onRegistered?.call(email);
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      navigator.popUntil((route) => route.isFirst);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Akun berhasil dibuat. Silakan masuk.')),
      );
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _generalError = error.message;
          _fieldErrors = error.fieldErrors;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                // HEADER
                SizedBox(
                  height: 58,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Text(
                        'Daftar',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                        ),
                      ),
                      Positioned(
                        left: 10,
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back,
                            size: 27,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // FORM
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(25, 14, 25, 20),
                      children: [
                        const Text(
                          'Selamat Datang!',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF171717),
                            letterSpacing: -0.3,
                          ),
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Ayo buat akun kamu!',
                          style: TextStyle(fontSize: 14, color: muted),
                        ),

                        if (_generalError != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _generalError!,
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ],

                        const SizedBox(height: 26),

                        _AuthInput(
                          label: 'Nama',
                          hint: 'Masukkan nama lengkap',
                          icon: Icons.person_outline,
                          controller: _nameController,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama wajib diisi';
                            }
                            return null;
                          },
                          serverError: _fieldErrors['name'],
                          onChanged: (_) => _clearServerError('name'),
                        ),

                        const SizedBox(height: 16),

                        _AuthInput(
                          label: 'Email',
                          hint: 'Masukkan email',
                          icon: Icons.mail_outline,
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email wajib diisi';
                            }
                            if (!value.contains('@') || !value.contains('.')) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                          serverError: _fieldErrors['email'],
                          onChanged: (_) => _clearServerError('email'),
                        ),

                        const SizedBox(height: 16),

                        _AuthInput(
                          label: 'Nomor Telepon',
                          hint: 'Masukkan nomor telepon',
                          icon: Icons.phone_outlined,
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nomor telepon wajib diisi';
                            }
                            if (value.length < 10) {
                              return 'Nomor telepon tidak valid';
                            }
                            return null;
                          },
                          serverError: _fieldErrors['phone'],
                          onChanged: (_) => _clearServerError('phone'),
                        ),

                        const SizedBox(height: 16),

                        _AuthInput(
                          label: 'Password',
                          hint: 'Masukkan password',
                          icon: Icons.lock_outline,
                          controller: _passwordController,
                          isPassword: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password wajib diisi';
                            }
                            if (value.length < 8) {
                              return 'Password minimal 8 karakter';
                            }
                            return null;
                          },
                          serverError: _fieldErrors['password'],
                          onChanged: (_) => _clearServerError('password'),
                        ),

                        const SizedBox(height: 16),

                        _AuthInput(
                          label: 'Konfirmasi Password',
                          hint: 'Masukkan ulang password',
                          icon: Icons.lock_outline,
                          controller: _confirmPasswordController,
                          isPassword: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Konfirmasi password wajib diisi';
                            }
                            if (value != _passwordController.text) {
                              return 'Password tidak sama';
                            }
                            return null;
                          },
                          serverError: _fieldErrors['password_confirmation'],
                          onChanged: (_) =>
                              _clearServerError('password_confirmation'),
                        ),

                        const SizedBox(height: 25),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 29,
                              height: 30,
                              child: Checkbox(
                                value: _agree,
                                activeColor: blue,
                                onChanged: (value) {
                                  setState(() {
                                    _agree = value ?? false;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Expanded(
                              child: Text(
                                'Saya setuju dengan kebijakan aplikasi',
                                style: TextStyle(color: muted, fontSize: 13),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: _isLoading ? null : _register,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF1767B7),
                              elevation: 3,
                              shadowColor: Colors.black26,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Daftar',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Sudah punya akun?',
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                            const SizedBox(width: 4),
                            TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      AuthPage(session: widget.session),
                                ),
                              ),
                              style: TextButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 12,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Masuk',
                                style: TextStyle(
                                  color: Color(0xFFF39A1F),
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===============================
// REUSABLE INPUT FIELD
// ===============================

class _AuthInput extends StatefulWidget {
  const _AuthInput({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.isPassword = false,
    this.keyboardType,
    this.validator,
    this.serverError,
    this.onChanged,
    this.palette,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool isPassword;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final String? serverError;
  final ValueChanged<String>? onChanged;
  final _LoginPalette? palette;

  @override
  State<_AuthInput> createState() => _AuthInputState();
}

class _AuthInputState extends State<_AuthInput> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: palette?.label ?? const Color(0xFF202020),
          ),
        ),

        const SizedBox(height: 8),

        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: TextFormField(
            controller: widget.controller,
            obscureText: widget.isPassword && _obscure,
            keyboardType: widget.keyboardType,
            validator: widget.validator,
            forceErrorText: widget.serverError,
            onChanged: widget.onChanged,
            style: TextStyle(
              fontSize: 15,
              color: palette?.inputText ?? const Color(0xFF344054),
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: TextStyle(
                fontSize: 14,
                color: palette?.hint ?? const Color(0xFF98A2B3),
              ),
              prefixIcon: Icon(
                widget.icon,
                size: 22,
                color: palette?.hint ?? const Color(0xFF718096),
              ),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      onPressed: () {
                        setState(() {
                          _obscure = !_obscure;
                        });
                      },
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 21,
                        color: palette?.hint ?? const Color(0xFF718096),
                      ),
                    )
                  : null,
              filled: true,
              fillColor: palette?.inputFill ?? Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide(color: palette?.inputBorder ?? line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide(color: palette?.inputBorder ?? line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(
                  color: Color(0xFF2684E8),
                  width: 1.3,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.redAccent),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Colors.redAccent,
                  width: 1.3,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
