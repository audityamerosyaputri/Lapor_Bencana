// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/material.dart';

import 'api_config.dart';
import 'auth_state.dart';
import 'home_page.dart' show HomeFooterScrollView;
import 'local_profile_state.dart';
import 'services/api_client.dart';
import 'widgets/app_asset_icon.dart';
import 'report_flow_page.dart' show ReportNavbar;

const _profileBlue = Color(0xFF1768C1);
const _profileNavy = Color(0xFF17385D);
const _profileMuted = Color(0xFF8193AA);
const _profileBorder = Color(0xFFDCE5EF);
const _profileCanvas = Color(0xFFF3F6FA);
const _profileDanger = Color(0xFFB5474B);

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _birthDateController;
  late final TextEditingController _addressController;
  Map<String, dynamic>? _apiProfile;
  bool _isSavingProfile = false;
  bool _notificationsEnabled = true;
  bool _editSelected = true;
  String _selectedLanguage = 'Bahasa Indonesia';

  LocalProfileState get _profile => LocalProfileState.instance;

  String get _activeProfileName {
    final authName = AuthState.instance.user?.name.trim() ?? '';
    return authName.isEmpty ? _profile.name : authName;
  }

  String get _activeProfileInitial =>
      _activeProfileName.isEmpty ? 'A' : _activeProfileName[0].toUpperCase();
  final ApiClient _apiClient = ApiClient(
    onUnauthorized: AuthState.instance.clearLocalSession,
  );

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _birthDateController = TextEditingController();
    _addressController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _goHome() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => route.isFirst);

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun Lapor Bencana?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (!mounted || shouldLogout != true) return;

    await AuthState.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/landing', (route) => false);
  }

  void _message(String value) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(value)));

  Future<void> _loadProfile() async {
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      if (mounted) {
        _message('Sesi login tidak ditemukan. Silakan masuk kembali.');
      }
      return;
    }

    try {
      final response = await _apiClient.get('/user', token: token);
      final decoded = ApiClient.decodeObject(response);
      if (response.statusCode != 200) {
        throw ApiException(
          ApiClient.messageFrom(
            decoded,
            'Data profil tidak dapat dimuat dari server.',
          ),
          statusCode: response.statusCode,
          body: decoded,
        );
      }
      final data = decoded['data'];
      final user = data is Map ? data['user'] : null;
      if (user is! Map) {
        throw Exception('Data profil dari server tidak valid.');
      }

      final profile = Map<String, dynamic>.from(user);
      if (!mounted) return;
      setState(() {
        _apiProfile = profile;
        _nameController.text = profile['name'] as String? ?? '';
        _emailController.text = profile['email'] as String? ?? '';
        _phoneController.text = profile['phone'] as String? ?? '';
        _birthDateController.text = _formatBirthDate(profile['date_of_birth']);
        _addressController.text = profile['address'] as String? ?? '';
      });
      final fetchedPhotoUrl = _normalizedPhotoUrl(
        profile['profile_photo_url'] ?? profile['profile_photo'],
      );
      if (fetchedPhotoUrl != null && fetchedPhotoUrl.isNotEmpty) {
        _profile.updatePhotoUrl(fetchedPhotoUrl);
      }
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } on Exception catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Exception: ', '');
        _message(message);
      }
    } catch (_) {
      if (mounted) _message('Data profil tidak dapat dimuat dari server.');
    }
  }

  String _formatBirthDate(Object? value) {
    if (value is! String || value.isEmpty) return '';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  void _resetForm() {
    final profile = _apiProfile;
    _nameController.text = profile?['name'] as String? ?? '';
    _emailController.text = profile?['email'] as String? ?? '';
    _phoneController.text = profile?['phone'] as String? ?? '';
    _birthDateController.text = _formatBirthDate(profile?['date_of_birth']);
    _addressController.text = profile?['address'] as String? ?? '';
    FocusScope.of(context).unfocus();
  }

  String? _apiBirthDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split('/');
    if (parts.length != 3) return trimmed;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return trimmed;
    return '${year.toString().padLeft(4, '0')}-'
        '${month.toString().padLeft(2, '0')}-'
        '${day.toString().padLeft(2, '0')}';
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSavingProfile) return;

    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      _message('Sesi login tidak ditemukan. Silakan masuk kembali.');
      return;
    }

    setState(() => _isSavingProfile = true);
    try {
      final response = await _apiClient.put(
        '/profile',
        token: token,
        body: {
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'date_of_birth': _apiBirthDate(_birthDateController.text),
          'address': _addressController.text.trim().isEmpty
              ? null
              : _addressController.text.trim(),
        },
      );
      final decoded = ApiClient.decodeObject(response);
      if (response.statusCode != 200) {
        throw ApiException(
          ApiClient.messageFrom(decoded, 'Perubahan profil gagal disimpan.'),
          statusCode: response.statusCode,
          body: decoded,
        );
      }
      final data = decoded['data'];
      final user = data is Map ? data['user'] : null;
      if (user is! Map) {
        throw Exception('Respons profil dari server tidak valid.');
      }

      final profile = Map<String, dynamic>.from(user);
      if (!mounted) return;
      setState(() {
        _apiProfile = profile;
        _nameController.text = profile['name'] as String? ?? '';
        _emailController.text = profile['email'] as String? ?? '';
        _phoneController.text = profile['phone'] as String? ?? '';
        _birthDateController.text = _formatBirthDate(profile['date_of_birth']);
        _addressController.text = profile['address'] as String? ?? '';
      });
      await AuthState.instance.updateUser(AuthUser.fromJson(profile));
      if (!mounted) return;
      _profile.update(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        birthDate: _birthDateController.text.trim(),
        address: _addressController.text.trim(),
      );
      FocusScope.of(context).unfocus();
      _message('Perubahan profil berhasil disimpan.');
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } on Exception catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''));
      }
    } catch (_) {
      if (mounted) _message('Perubahan profil gagal disimpan.');
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  String? _normalizedPhotoUrl(Object? value) {
    if (value is! String) return null;
    final photoPath = value.trim();
    if (photoPath.isEmpty) return null;

    final parsed = Uri.tryParse(photoPath);
    if (parsed != null && parsed.hasScheme && parsed.host.isNotEmpty) {
      return parsed.host == 'localhost' || parsed.host == '127.0.0.1'
          ? parsed
                .replace(host: 'lapor-bencana-api.test', port: null)
                .toString()
          : photoPath;
    }

    final baseUri = Uri.parse(ApiConfig.baseUrl);
    final basePath = baseUri.path.endsWith('/api')
        ? baseUri.path.substring(0, baseUri.path.length - 4)
        : baseUri.path;
    final hostUri = baseUri.replace(
      host: 'lapor-bencana-api.test',
      port: null,
      path: basePath,
      query: null,
      fragment: null,
    );
    final relativePath = photoPath.replaceFirst(RegExp(r'^/+'), '');
    final storagePath = relativePath.startsWith('storage/')
        ? relativePath
        : 'storage/$relativePath';
    return hostUri.resolve(storagePath).toString();
  }

  Future<void> _chooseBirthDate() async {
    final today = DateTime.now();
    final firstDate = DateTime(1900);
    final parts = _birthDateController.text.split('/');
    DateTime? currentDate;
    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);
      if (day != null && month != null && year != null) {
        final parsed = DateTime(year, month, day);
        if (parsed.year == year && parsed.month == month && parsed.day == day) {
          currentDate = parsed;
        }
      }
    }
    if (currentDate == null || currentDate.isBefore(firstDate)) {
      currentDate = today;
    } else if (currentDate.isAfter(today)) {
      currentDate = today;
    }

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: firstDate,
      lastDate: today,
    );
    if (!mounted || selectedDate == null) return;
    _birthDateController.text =
        '${selectedDate.day.toString().padLeft(2, '0')}/'
        '${selectedDate.month.toString().padLeft(2, '0')}/'
        '${selectedDate.year}';
  }

  void _openAddressInMaps() {
    final address = _addressController.text.trim();
    final query = address.isEmpty ? 'Padang, Sumatera Barat' : address;
    final mapsUrl = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    try {
      html.window.open(mapsUrl.toString(), '_blank');
    } catch (_) {
      _message(
        'Google Maps tidak dapat dibuka. Izinkan pop-up lalu coba lagi.',
      );
    }
  }

  Future<void> _choosePhoto() async {
    final input = html.FileUploadInputElement()
      ..accept = 'image/jpeg,image/png';
    input.click();
    await input.onChange.first;
    final files = input.files;
    if (files == null || files.isEmpty || !mounted) return;
    final file = files.first;
    if (file.type != 'image/jpeg' && file.type != 'image/png') {
      _message('Pilih foto JPG atau PNG.');
      return;
    }
    if (file.size > 2 * 1024 * 1024) {
      _message('Ukuran foto maksimal 2 MB.');
      return;
    }
    final reader = html.FileReader()..readAsDataUrl(file);
    await reader.onLoad.first;
    if (!mounted || reader.result is! String) return;
    final dataUrl = reader.result as String;
    try {
      final bytes = base64Decode(dataUrl.split(',').last);
      _profile.updatePhoto(bytes);
      _message('Foto profil diperbarui secara lokal.');
    } on FormatException {
      _message('Foto tidak dapat dibaca. Silakan pilih file JPG atau PNG.');
    }
  }

  Future<void> _showPasswordDialog() async {
    final oldPassword = TextEditingController();
    final newPassword = TextEditingController();
    final confirmation = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var submitting = false;
    final passwordChanged = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Ubah Password'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 390,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogPasswordField('Password lama', oldPassword),
                  const SizedBox(height: 14),
                  _dialogPasswordField('Password baru', newPassword),
                  const SizedBox(height: 14),
                  _dialogPasswordField(
                    'Konfirmasi password baru',
                    confirmation,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      if (newPassword.text != confirmation.text) {
                        _message('Konfirmasi password baru belum sama.');
                        return;
                      }
                      final navigator = Navigator.of(dialogContext);
                      final messenger = ScaffoldMessenger.of(context);
                      setDialogState(() => submitting = true);
                      final error = await _updatePassword(
                        currentPassword: oldPassword.text,
                        newPassword: newPassword.text,
                        confirmation: confirmation.text,
                      );
                      if (!dialogContext.mounted || !navigator.mounted) return;
                      if (!mounted) {
                        navigator.pop();
                        return;
                      }
                      if (error != null) {
                        setDialogState(() => submitting = false);
                        if (messenger.mounted) {
                          messenger
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(content: Text(error)));
                        }
                        return;
                      }
                      oldPassword.clear();
                      newPassword.clear();
                      confirmation.clear();
                      navigator.pop(true);
                    },
              style: FilledButton.styleFrom(backgroundColor: _profileBlue),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    oldPassword.dispose();
    newPassword.dispose();
    confirmation.dispose();
    if (passwordChanged == true && mounted) {
      await _waitForNextFrame();
      if (!mounted) return;
      await AuthState.instance.clearLocalSession();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  Future<void> _waitForNextFrame() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  Future<String?> _updatePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      return 'Sesi login tidak ditemukan. Silakan masuk kembali.';
    }

    try {
      final response = await _apiClient.put(
        '/profile/password',
        token: token,
        body: {
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': confirmation,
        },
      );
      final decoded = ApiClient.decodeObject(response);
      if (response.statusCode == 200) {
        return null;
      }
      if (decoded['message'] is String) {
        return decoded['message'] as String;
      }
      return 'Password gagal diubah. Silakan coba lagi.';
    } on ApiException catch (error) {
      return error.message;
    } on Exception catch (error) {
      return error.toString().replaceFirst('Exception: ', '');
    } catch (_) {
      return 'Password gagal diubah. Silakan coba lagi.';
    }
  }

  Widget _dialogPasswordField(String label, TextEditingController controller) =>
      TextFormField(
        controller: controller,
        obscureText: true,
        validator: (value) =>
            value == null || value.isEmpty ? 'Bagian ini wajib diisi.' : null,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

  Future<void> _showNotificationDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Notifikasi'),
          content: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Aktifkan notifikasi'),
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() => _notificationsEnabled = value);
              setDialogState(() {});
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog() => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Bahasa'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final language in ['Bahasa Indonesia', 'Bahasa Inggris'])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                _selectedLanguage == language
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: _profileBlue,
              ),
              title: Text(language),
              onTap: () {
                setState(() => _selectedLanguage = language);
                Navigator.of(dialogContext).pop();
              },
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _profileCanvas,
    body: Column(
      children: [
        ReportNavbar(
          activeMenu: 'Profil',
          onLogoTap: _goHome,
          onHomeTap: _goHome,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 1000;
              return HomeFooterScrollView(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 20 : 60,
                    38,
                    compact ? 20 : 60,
                    72,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Profil Saya',
                            style: TextStyle(
                              color: _profileBlue,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 22),
                          if (compact)
                            Column(
                              children: [
                                _profilePanel(),
                                const SizedBox(height: 20),
                                _profileFormsColumn(compact: true),
                              ],
                            )
                          else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(width: 380, child: _profilePanel()),
                                const SizedBox(width: 20),
                                Expanded(child: _profileFormsColumn()),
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

  Widget _profilePanel() => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _profileBorder),
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080F2B46),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        _largeAvatar(),
        const SizedBox(height: 9),
        AnimatedBuilder(
          animation: _profile,
          builder: (context, _) => Column(
            children: [
              Text(
                _apiProfile?['name'] as String? ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _profileNavy,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _apiProfile?['phone'] as String? ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _profileMuted, fontSize: 13),
              ),
              Text(
                _apiProfile?['email'] as String? ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _profileMuted, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _choosePhoto,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(38),
            foregroundColor: _profileNavy,
            backgroundColor: const Color(0xFFF1F7FF),
            side: const BorderSide(color: Color(0xFFB7D4FC)),
            shape: const StadiumBorder(),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppAssetIcon('common/photo', size: 17),
              SizedBox(width: 7),
              Text(
                'Ubah Foto Profil',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _statistics(),
        const SizedBox(height: 18),
        const Divider(color: Color(0xFFEDF1F6)),
        const SizedBox(height: 16),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'AKUN',
            style: TextStyle(
              color: _profileNavy,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _accountItem(
          icon: Icons.person_outline,
          title: 'Edit Profil',
          subtitle: 'Nama, foto, alamat',
          selected: _editSelected,
          onTap: () => setState(() => _editSelected = true),
        ),
        const SizedBox(height: 8),
        _accountItem(
          icon: Icons.lock_outline,
          title: 'Ubah Password',
          onTap: _showPasswordDialog,
        ),
        const SizedBox(height: 21),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'PREFERENSI',
            style: TextStyle(
              color: _profileNavy,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _accountItem(
          icon: Icons.notifications_none_outlined,
          title: 'Notifikasi',
          onTap: _showNotificationDialog,
        ),
        const SizedBox(height: 8),
        _accountItem(
          icon: Icons.language_outlined,
          title: 'Bahasa',
          subtitle: _selectedLanguage,
          onTap: _showLanguageDialog,
        ),
        const SizedBox(height: 21),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'LAINNYA',
            style: TextStyle(
              color: _profileNavy,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _accountItem(
          icon: Icons.logout_outlined,
          title: 'Keluar dari Akun',
          destructive: true,
          onTap: _confirmLogout,
        ),
      ],
    ),
  );

  Widget _largeAvatar() => AnimatedBuilder(
    animation: _profile,
    builder: (context, _) {
      final image = _profileImageProvider();
      return SizedBox(
        width: 82,
        height: 82,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 39,
              backgroundColor: _profileBlue,
              backgroundImage: image,
              child: image == null
                  ? Text(
                      _activeProfileInitial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 28,
                      ),
                    )
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 2,
              child: Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  color: const Color(0xFF19CF63),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _statistics() => Row(
    children: [
      _statBox(
        '7',
        'Laporan',
        const Color(0xFF1768C1),
        const AppAssetIcon('common/report', size: 23),
      ),
      const SizedBox(width: 8),
      _statBox(
        '5',
        'Selesai',
        const Color(0xFF23804F),
        const Icon(Icons.check_circle_outline, size: 23),
      ),
      const SizedBox(width: 8),
      _statBox(
        '120',
        'Poin',
        const Color(0xFFB7790A),
        const Icon(Icons.star_outline, size: 23),
      ),
    ],
  );

  Widget _statBox(String value, String label, Color color, Widget icon) =>
      Expanded(
        child: Container(
          height: 78,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  color: _profileNavy,
                  fontWeight: FontWeight.w800,
                  fontSize: 19,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: _profileMuted, fontSize: 10),
              ),
            ],
          ),
        ),
      );

  Widget _accountItem({
    required IconData icon,
    required String title,
    String? subtitle,
    bool selected = false,
    bool destructive = false,
    required VoidCallback onTap,
  }) => Material(
    color: selected
        ? const Color(0xFFEAF3FE)
        : destructive
        ? const Color(0xFFFFFBFB)
        : Colors.white,
    borderRadius: BorderRadius.circular(11),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected
                ? const Color(0xFFB7D4FC)
                : destructive
                ? const Color(0xFFF2C8C8)
                : _profileBorder,
          ),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFD8EAFE)
                    : destructive
                    ? const Color(0xFFFFF3F3)
                    : const Color(0xFFF0F5FB),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 19,
                color: destructive ? _profileDanger : _profileBlue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: selected
                          ? _profileBlue
                          : destructive
                          ? _profileDanger
                          : _profileNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: selected
                            ? const Color(0xFF52769E)
                            : destructive
                            ? _profileDanger
                            : _profileMuted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 17,
              color: selected
                  ? _profileBlue
                  : destructive
                  ? _profileDanger
                  : _profileMuted,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _profileFormsColumn({bool compact = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _editPanel(compact: compact),
      const SizedBox(height: 18),
      _passwordCard(),
      const SizedBox(height: 18),
      _accountItem(
        icon: Icons.logout_outlined,
        title: 'Keluar dari Akun',
        destructive: true,
        onTap: _confirmLogout,
      ),
    ],
  );

  Widget _editPanel({required bool compact}) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(compact ? 20 : 28, 24, compact ? 20 : 28, 24),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _profileBorder),
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080F2B46),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Edit Profil',
            style: TextStyle(
              color: Color(0xFF253247),
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Perbarui informasi pribadi Anda',
            style: TextStyle(color: _profileMuted, fontSize: 13),
          ),
          const SizedBox(height: 15),
          const Divider(color: Color(0xFFEDF1F6), height: 1),
          const SizedBox(height: 20),
          Row(
            children: [
              _editAvatar(),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OutlinedButton(
                    onPressed: _choosePhoto,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFF1F7FF),
                      foregroundColor: _profileNavy,
                      side: const BorderSide(color: Color(0xFFB7D4FC)),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(132, 38),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppAssetIcon('common/photo', size: 17),
                        SizedBox(width: 6),
                        Text(
                          'Ganti Foto',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'JPG/PNG, maks 2MB',
                    style: TextStyle(color: _profileMuted, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final oneColumn = constraints.maxWidth < 620;
              final fieldWidth = oneColumn
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 28) / 2;
              return Wrap(
                spacing: 28,
                runSpacing: 10,
                children: [
                  _field(
                    'Nama Lengkap',
                    _nameController,
                    width: fieldWidth,
                    labelIcon: Icons.person_outline,
                    requiredField: true,
                  ),
                  _field(
                    'Email',
                    _emailController,
                    width: fieldWidth,
                    labelIcon: Icons.email_outlined,
                    requiredField: true,
                    email: true,
                  ),
                  _field(
                    'Nomor HP',
                    _phoneController,
                    width: fieldWidth,
                    labelIcon: Icons.phone_outlined,
                    labelAsset: 'common/phone',
                    requiredField: true,
                  ),
                  _field(
                    'Tanggal Lahir',
                    _birthDateController,
                    width: fieldWidth,
                    labelIcon: Icons.calendar_today_outlined,
                    labelAsset: 'common/calendar',
                    hint: 'DD/MM/YYYY',
                    suffixIcon: Icons.calendar_today_outlined,
                    suffixAsset: 'common/calendar',
                    readOnly: true,
                    onTap: _chooseBirthDate,
                    suffixIconTap: _chooseBirthDate,
                  ),
                  _field(
                    'Alamat',
                    _addressController,
                    width: constraints.maxWidth,
                    labelIcon: Icons.location_on_outlined,
                    labelAsset: 'common/location',
                    hint: 'Masukkan alamat lengkap',
                    maxLines: 1,
                    suffixIcon: Icons.location_on_outlined,
                    suffixAsset: 'common/location',
                    suffixIconTap: _openAddressInMaps,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const Divider(color: Color(0xFFEDF1F6), height: 1),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            children: [
              OutlinedButton(
                onPressed: _resetForm,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _profileNavy,
                  side: const BorderSide(color: _profileBorder),
                  minimumSize: const Size(116, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Batal',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton(
                onPressed: _isSavingProfile ? null : _saveProfile,
                style: FilledButton.styleFrom(
                  backgroundColor: _profileBlue,
                  minimumSize: const Size(164, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: const StadiumBorder(),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.save_outlined, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Simpan Perubahan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _passwordCard() => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: _showPasswordDialog,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 100),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          border: Border.all(color: _profileBorder),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080F2B46),
              blurRadius: 12,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Color(0xFFF0F5FB),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline,
                size: 22,
                color: _profileBlue,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ubah Password',
                    style: TextStyle(
                      color: _profileNavy,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Atur password baru untuk keamanan akun Anda.',
                    style: TextStyle(color: _profileMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _profileMuted),
          ],
        ),
      ),
    ),
  );

  Widget _editAvatar() => AnimatedBuilder(
    animation: _profile,
    builder: (context, _) {
      final image = _profileImageProvider();
      return CircleAvatar(
        radius: 36,
        backgroundColor: _profileBlue,
        backgroundImage: image,
        child: image == null
            ? Text(
                _activeProfileInitial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              )
            : null,
      );
    },
  );

  ImageProvider<Object>? _profileImageProvider() {
    final bytes = _profile.photoBytes;
    if (bytes != null) return MemoryImage(bytes);
    final url = _profile.photoUrl;
    if (url == null || url.isEmpty) return null;
    return NetworkImage(url);
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required double width,
    bool requiredField = false,
    bool email = false,
    String? hint,
    int maxLines = 1,
    IconData? labelIcon,
    IconData? suffixIcon,
    String? labelAsset,
    String? suffixAsset,
    bool readOnly = false,
    VoidCallback? onTap,
    VoidCallback? suffixIconTap,
  }) => SizedBox(
    width: width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (labelIcon != null || labelAsset != null) ...[
              if (labelAsset != null)
                AppAssetIcon(labelAsset, size: 17)
              else
                Icon(labelIcon!, size: 17, color: _profileMuted),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF344258),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (requiredField && text.isEmpty) return 'Bagian ini wajib diisi.';
            if (email && text.isNotEmpty && !text.contains('@')) {
              return 'Masukkan email yang valid.';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: _profileBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: _profileBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: _profileBlue),
            ),
            suffixIcon: suffixIcon == null && suffixAsset == null
                ? null
                : suffixIconTap == null
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: suffixAsset != null
                        ? AppAssetIcon(suffixAsset, size: 17)
                        : Icon(suffixIcon!, size: 17, color: _profileMuted),
                  )
                : IconButton(
                    onPressed: suffixIconTap,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: suffixAsset != null
                        ? AppAssetIcon(suffixAsset, size: 17)
                        : Icon(suffixIcon!, size: 17, color: _profileMuted),
                  ),
          ),
        ),
      ],
    ),
  );
}
