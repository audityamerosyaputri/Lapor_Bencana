// This page uses the browser file picker for optional SOS photos.
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/material.dart';

import '../auth_state.dart';
import '../models/disaster_category.dart';
import '../services/api_client.dart';
import '../services/sos_completion_api.dart';

const _canvas = Color(0xFFF3F6FA);
const _navy = Color(0xFF17385D);
const _muted = Color(0xFF69778C);
const _primaryBlue = Color(0xFF1967C5);

class _SectionTag extends StatelessWidget {
  const _SectionTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF2FC),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: _navy,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class SosCompletionPage extends StatefulWidget {
  const SosCompletionPage({required this.reportId, super.key});

  final String reportId;

  @override
  State<SosCompletionPage> createState() => _SosCompletionPageState();
}

class _SosCompletionPageState extends State<SosCompletionPage> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiClient(onUnauthorized: AuthState.instance.clearLocalSession);
  final _countController = TextEditingController();
  final _conditionOtherController = TextEditingController();
  final _notesController = TextEditingController();
  List<DisasterCategory> _categories = const [];
  final Set<String> _needs = <String>{};
  final List<MultipartUploadFile> _photos = <MultipartUploadFile>[];
  String? _selectedCategoryOption;
  String? _selectedCondition;
  String? _loadError;
  bool _hasVictims = false;
  bool _loading = true;
  bool _saving = false;
  bool _success = false;

  static const _conditions = <String>[
    'Dalam keadaan terancam',
    'Terjebak dan tidak bisa keluar',
    'Mengalami luka',
    'Ada anggota keluarga yang terluka',
    'Membutuhkan evakuasi',
    'Kondisi lainnya',
  ];

  static const _needOptions = <String>[
    'Evakuasi',
    'Pertolongan medis',
    'Makanan',
    'Air bersih',
    'Tempat pengungsian',
    'Bantuan lainnya',
  ];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _loadError = 'Sesi login tidak ditemukan. Silakan masuk kembali.';
      });
      return;
    }
    try {
      final response = await _api.get('/disaster-categories', token: token);
      final body = ApiClient.decodeObject(response);
      if (response.statusCode != 200) {
        throw ApiException(
          response.statusCode == 401
              ? 'Sesi login berakhir. Silakan masuk kembali.'
              : ApiClient.messageFrom(body, 'Kategori bencana gagal dimuat.'),
          statusCode: response.statusCode,
          body: body,
        );
      }
      final data = body['data'];
      final values = data is Map ? data['categories'] : null;
      if (values is! List) {
        throw const ApiException('Daftar kategori dari server tidak valid.');
      }
      final categories = values
          .whereType<Map>()
          .map(
            (value) =>
                DisasterCategory.fromJson(Map<String, dynamic>.from(value)),
          )
          .where((category) => category.id > 0 && category.isActive)
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _loading = false;
        _selectedCategoryOption = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = _messageFor(error);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Kategori bencana gagal dimuat. Periksa koneksi internet.';
      });
    }
  }

  List<SosCategoryOption> get _availableCategoryOptions => sosCategoryOptions
      .where((option) => _categoryFor(option) != null)
      .toList(growable: false);

  DisasterCategory? _categoryFor(SosCategoryOption option) =>
      resolveSosCategory(_categories, option);

  String _messageFor(ApiException error) => switch (error.statusCode) {
    401 => 'Sesi login berakhir. Silakan masuk kembali.',
    403 => 'Akun ini tidak memiliki akses untuk melengkapi laporan SOS.',
    404 => 'Laporan SOS tidak ditemukan atau tidak dapat diakses.',
    422 => error.message,
    _ => error.message,
  };

  Future<void> _choosePhotos() async {
    if (_saving || _success) return;
    final input = html.FileUploadInputElement()
      ..accept = 'image/jpeg,image/png,image/webp'
      ..multiple = true;
    input.click();
    await input.onChange.first;
    if (!mounted) return;
    final selected = input.files ?? <html.File>[];
    final remaining = 10 - _photos.length;
    if (selected.isEmpty) return;
    if (remaining <= 0) {
      _showMessage('Maksimal 10 foto dapat ditambahkan.');
      return;
    }
    var added = 0;
    for (final file in selected.take(remaining)) {
      if (file.size > 5 * 1024 * 1024) {
        _showMessage('${file.name} melebihi batas 5 MB.');
        continue;
      }
      if (!const {
        'image/jpeg',
        'image/png',
        'image/webp',
      }.contains(file.type)) {
        _showMessage('${file.name} harus berformat JPG, PNG, atau WEBP.');
        continue;
      }
      final reader = html.FileReader()..readAsDataUrl(file);
      await reader.onLoad.first;
      final result = reader.result;
      if (result is String) {
        _photos.add(
          MultipartUploadFile(
            bytes: base64Decode(result.split(',').last),
            filename: file.name,
            contentType: file.type,
          ),
        );
        added++;
      }
    }
    if (!mounted) return;
    setState(() {});
    if (added > 0) _showMessage('$added foto ditambahkan.');
  }

  Future<void> _save() async {
    if (_saving || _success || !_formKey.currentState!.validate()) return;
    SosCategoryOption? option;
    for (final candidate in sosCategoryOptions) {
      if (candidate.label == _selectedCategoryOption) {
        option = candidate;
        break;
      }
    }
    final category = option == null ? null : _categoryFor(option);
    if (category == null) {
      _showMessage('Kategori bencana tidak tersedia. Muat ulang halaman.');
      return;
    }
    final condition = _selectedCondition == 'Kondisi lainnya'
        ? _conditionOtherController.text.trim()
        : _selectedCondition!;
    final token = AuthState.instance.token;
    if (token == null || token.isEmpty) {
      _showMessage('Sesi login tidak ditemukan. Silakan masuk kembali.');
      return;
    }
    setState(() => _saving = true);
    try {
      await completeSosReport(
        client: _api,
        token: token,
        reportId: widget.reportId,
        fields: buildSosCompletionFields(
          categoryId: category.id,
          condition: condition,
          hasVictims: _hasVictims,
          victimCount: _hasVictims ? int.parse(_countController.text) : 0,
          needs: _needOptions.where(_needs.contains).toList(growable: false),
          additionalNotes: _notesController.text,
        ),
        photos: List<MultipartUploadFile>.unmodifiable(_photos),
      );
      if (!mounted) return;
      setState(() {
        _success = true;
        _saving = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(_messageFor(error));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Informasi belum berhasil disimpan. Periksa koneksi.');
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _goHome() =>
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);

  void _goHistory() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/history', (route) => route.isFirst);

  @override
  void dispose() {
    _countController.dispose();
    _conditionOtherController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _canvas,
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: _navy,
      title: const Text('Pelengkapan Informasi SOS'),
      elevation: 0,
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _success
              ? _successView()
              : _loadError != null
              ? _errorView()
              : _formView(),
        ),
      ),
    ),
  );

  Widget _successView() => Padding(
    padding: const EdgeInsets.all(20),
    child: _card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: const Color(0xFFE7F5EC),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.check_circle,
              color: Color(0xFF168344),
              size: 42,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Informasi SOS berhasil dilengkapi',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Laporan ${widget.reportId} telah diperbarui.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _goHome,
              child: const Text('Kembali ke Beranda'),
            ),
          ),
          TextButton(onPressed: _goHistory, child: const Text('Lihat Riwayat')),
        ],
      ),
    ),
  );

  Widget _errorView() => Padding(
    padding: const EdgeInsets.all(20),
    child: _card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 52),
          const SizedBox(height: 12),
          Text(_loadError!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: _loadCategories,
            child: const Text('Coba muat ulang'),
          ),
          TextButton(
            onPressed: _goHome,
            child: const Text('Kembali ke Beranda'),
          ),
        ],
      ),
    ),
  );

  Widget _formView() => Form(
    key: _formKey,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lengkapi informasi agar petugas memahami situasi Anda.',
                style: TextStyle(color: _muted, height: 1.4),
              ),
              const SizedBox(height: 16),
              const Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _SectionTag(label: 'Bencana'),
                  _SectionTag(label: 'Korban'),
                  _SectionTag(label: 'Bantuan'),
                  _SectionTag(label: 'Catatan'),
                  _SectionTag(label: 'Foto'),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Laporan SOS tersimpan',
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 4),
              Text(
                'ID laporan ${widget.reportId}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 16),
              _sectionTitle('Jenis bencana'),
              DropdownButtonFormField<String>(
                value: _selectedCategoryOption,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Pilih jenis bencana',
                ),
                items: _availableCategoryOptions
                    .map(
                      (option) => DropdownMenuItem(
                        value: option.label,
                        child: Text(option.label),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _saving || _availableCategoryOptions.isEmpty
                    ? null
                    : (value) =>
                          setState(() => _selectedCategoryOption = value),
                validator: (value) =>
                    value == null ? 'Pilih kategori yang tersedia.' : null,
              ),
              if (_availableCategoryOptions.length <
                  sosCategoryOptions.length) ...[
                const SizedBox(height: 7),
                const Text(
                  'Pilihan mengikuti kategori aktif yang tersedia dari server.',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 18),
              _sectionTitle('Kondisi yang dialami'),
              DropdownButtonFormField<String>(
                value: _selectedCondition,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Pilih kondisi',
                ),
                items: _conditions
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(growable: false),
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _selectedCondition = value),
                validator: (value) =>
                    value == null ? 'Pilih kondisi yang dialami.' : null,
              ),
              if (_selectedCondition == 'Kondisi lainnya') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _conditionOtherController,
                  enabled: !_saving,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Jelaskan kondisi',
                    border: OutlineInputBorder(),
                  ),
                  validator: (_) =>
                      _selectedCondition == 'Kondisi lainnya' &&
                          _conditionOtherController.text.trim().isEmpty
                      ? 'Jelaskan kondisi yang dialami.'
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _hasVictims,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _hasVictims = value),
                title: const Text('Ada korban?'),
                subtitle: const Text(
                  'Jika ada korban, jumlahnya perlu diketahui untuk dikirim.',
                ),
              ),
              if (_hasVictims)
                TextFormField(
                  controller: _countController,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah korban',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (!_hasVictims) return null;
                    final count = int.tryParse(value?.trim() ?? '');
                    return count == null || count < 1
                        ? 'Masukkan jumlah korban minimal 1.'
                        : null;
                  },
                ),
              const SizedBox(height: 18),
              _sectionTitle('Kebutuhan bantuan (opsional)'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _needOptions
                    .map(
                      (need) => FilterChip(
                        label: Text(need),
                        selected: _needs.contains(need),
                        onSelected: _saving
                            ? null
                            : (selected) => setState(() {
                                selected
                                    ? _needs.add(need)
                                    : _needs.remove(need);
                              }),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 12),
              _sectionTitle('Keterangan tambahan (opsional)'),
              TextFormField(
                controller: _notesController,
                enabled: !_saving,
                maxLines: 4,
                maxLength: 10000,
                decoration: const InputDecoration(
                  labelText: 'Keterangan tambahan',
                  hintText: 'Jelaskan kondisi atau kejadian secara singkat.',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              _sectionTitle('Foto kejadian (opsional)'),
              Text(
                'JPG, PNG, atau WEBP. Maksimal 5 MB per foto dan 10 foto.',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _saving ? null : _choosePhotos,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _photos.isEmpty
                      ? 'Pilih foto'
                      : 'Tambah foto (${_photos.length}/10)',
                ),
              ),
              if (_photos.isNotEmpty) ...[
                const SizedBox(height: 6),
                ..._photos.asMap().entries.map(
                  (entry) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        entry.value.bytes,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.image_outlined),
                        ),
                      ),
                    ),
                    title: Text(
                      entry.value.filename,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      tooltip: 'Hapus foto pilihan',
                      onPressed: _saving
                          ? null
                          : () => setState(() => _photos.removeAt(entry.key)),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Menyimpan...' : 'Kirim pelengkapan'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: _saving ? null : _goHome,
                  child: const Text('Lewati dan kembali ke Beranda'),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Row(
        children: [
          Icon(_sectionIcon(title), size: 18, color: _primaryBlue),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, color: _navy),
            ),
          ),
        ],
      ),
    ),
  );

  IconData _sectionIcon(String title) {
    if (title.startsWith('Jenis')) return Icons.crisis_alert_outlined;
    if (title.startsWith('Kondisi')) return Icons.health_and_safety_outlined;
    if (title.startsWith('Kebutuhan')) return Icons.volunteer_activism_outlined;
    if (title.startsWith('Foto')) return Icons.photo_camera_back_outlined;
    return Icons.notes_outlined;
  }

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}
