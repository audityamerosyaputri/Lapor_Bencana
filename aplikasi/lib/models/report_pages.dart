part of '../main.dart';

const _fatalStatusRed = Color(0xFFB4232E);

class ReportStatusEvent {
  const ReportStatusEvent({
    required this.previousStatus,
    required this.newStatus,
    required this.changedAt,
    this.note = '',
  });

  final String previousStatus;
  final String newStatus;
  final String changedAt;
  final String note;

  factory ReportStatusEvent.fromJson(Map<String, dynamic> json) =>
      ReportStatusEvent(
        previousStatus: json['previousStatus']?.toString() ?? '',
        newStatus: json['newStatus']?.toString() ?? '',
        changedAt: json['changedAt']?.toString() ?? '',
        note: json['note']?.toString() ?? '',
      );

  factory ReportStatusEvent.fromApiJson(Map<String, dynamic> json) =>
      ReportStatusEvent(
        previousStatus: json['status_sebelumnya']?.toString() ?? '',
        newStatus: json['status_baru']?.toString() ?? '',
        changedAt: json['changed_at']?.toString() ?? '',
        note: json['keterangan']?.toString() ?? '',
      );

  Map<String, Object?> toJson() => {
    'previousStatus': previousStatus,
    'newStatus': newStatus,
    'changedAt': changedAt,
    'note': note,
  };
}

class ReportData {
  ReportData({
    required this.id,
    required this.kind,
    required this.location,
    required this.victims,
    required this.condition,
    required this.needs,
    required this.description,
    required this.number,
    this.title = '',
    this.address = '',
    this.eventDate = '',
    this.eventTime = '',
    this.createdAt = '',
    this.status = 'Belum terkirim',
    this.latitude,
    this.longitude,
    this.verifiedAt = '',
    this.followedUpAt = '',
    this.completedAt = '',
    this.photos = const [],
    this.photoPaths = const [],
    this.statusHistory = const [],
    this.conditionGood = 0,
    this.conditionMinorInjury = 0,
    this.conditionModerateInjury = 0,
    this.conditionSevereInjury = 0,
    this.conditionDeceased = 0,
    this.conditionUnknown = 0,
    this.vulnerableChildren = 0,
    this.vulnerableInfants = 0,
    this.vulnerableElderly = 0,
    this.vulnerableDisabilities = 0,
    this.vulnerablePregnant = 0,
  });
  final String id, kind, location, condition, description, number;
  final String title;
  final String address, eventDate, eventTime, createdAt, status;
  final String verifiedAt, followedUpAt, completedAt;
  final double? latitude, longitude;
  final int victims;
  final List<String> needs;
  final List<Uint8List> photos;
  final List<String> photoPaths;
  final List<ReportStatusEvent> statusHistory;
  final int conditionGood;
  final int conditionMinorInjury;
  final int conditionModerateInjury;
  final int conditionSevereInjury;
  final int conditionDeceased;
  final int conditionUnknown;
  final int vulnerableChildren;
  final int vulnerableInfants;
  final int vulnerableElderly;
  final int vulnerableDisabilities;
  final int vulnerablePregnant;

  bool get isOnlineReport =>
      number.startsWith('LB') &&
      status.trim().toLowerCase() != 'belum terkirim';

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind,
    'location': location,
    'victims': victims,
    'condition': condition,
    'needs': needs,
    'description': description,
    'number': number,
    'title': title,
    'address': address,
    'eventDate': eventDate,
    'eventTime': eventTime,
    'createdAt': createdAt,
    'status': status,
    'latitude': latitude,
    'longitude': longitude,
    'verifiedAt': verifiedAt,
    'followedUpAt': followedUpAt,
    'completedAt': completedAt,
    'photoPaths': photoPaths,
    'statusHistory': statusHistory.map((event) => event.toJson()).toList(),
    'conditionGood': conditionGood,
    'conditionMinorInjury': conditionMinorInjury,
    'conditionModerateInjury': conditionModerateInjury,
    'conditionSevereInjury': conditionSevereInjury,
    'conditionDeceased': conditionDeceased,
    'conditionUnknown': conditionUnknown,
    'vulnerableChildren': vulnerableChildren,
    'vulnerableInfants': vulnerableInfants,
    'vulnerableElderly': vulnerableElderly,
    'vulnerableDisabilities': vulnerableDisabilities,
    'vulnerablePregnant': vulnerablePregnant,
  };

  factory ReportData.fromJson(Map<String, dynamic> json) => ReportData(
    id: (json['id'] as String?) ?? (json['number'] as String? ?? ''),
    kind: json['kind'] as String? ?? '',
    location: json['location'] as String? ?? '',
    victims: json['victims'] as int? ?? 0,
    condition: json['condition'] as String? ?? '',
    needs: (json['needs'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(),
    description: json['description'] as String? ?? '',
    number: json['number'] as String? ?? '',
    title: json['title'] as String? ?? '',
    address: json['address'] as String? ?? '',
    eventDate: json['eventDate'] as String? ?? '',
    eventTime: json['eventTime'] as String? ?? '',
    createdAt:
        json['createdAt'] as String? ?? _createdAtFromId(json['id'] as String?),
    status: json['status'] as String? ?? 'Belum terkirim',
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    verifiedAt: json['verifiedAt'] as String? ?? '',
    followedUpAt: json['followedUpAt'] as String? ?? '',
    completedAt: json['completedAt'] as String? ?? '',
    photoPaths: (json['photoPaths'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(),
    conditionGood: _storedCount(json['conditionGood']),
    conditionMinorInjury: _storedCount(json['conditionMinorInjury']),
    conditionModerateInjury: _storedCount(json['conditionModerateInjury']),
    conditionSevereInjury: _storedCount(json['conditionSevereInjury']),
    conditionDeceased: _storedCount(json['conditionDeceased']),
    conditionUnknown: _storedCount(json['conditionUnknown']),
    vulnerableChildren: _storedCount(json['vulnerableChildren']),
    vulnerableInfants: _storedCount(json['vulnerableInfants']),
    vulnerableElderly: _storedCount(json['vulnerableElderly']),
    vulnerableDisabilities: _storedCount(json['vulnerableDisabilities']),
    vulnerablePregnant: _storedCount(json['vulnerablePregnant']),
    statusHistory: (json['statusHistory'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map(
          (event) =>
              ReportStatusEvent.fromJson(Map<String, dynamic>.from(event)),
        )
        .toList(),
  );

  factory ReportData.fromApiJson(Map<String, dynamic> json) {
    final id = _apiString(json['id']);

    String statusLabel(Object? value) {
      final text = _apiString(value).trim();
      if (text.isEmpty) return '';
      return text[0].toUpperCase() + text.substring(1).replaceAll('_', ' ');
    }

    final needs = <String>[];
    final needsValue = json['needs'];
    if (needsValue is List) {
      for (final item in needsValue) {
        final name = item is Map
            ? _apiString(item['item_name'])
            : _apiString(item);
        if (name.isNotEmpty) needs.add(name);
      }
    }

    final photoPaths = <String>[];
    final photosValue = json['photos'];
    if (photosValue is List) {
      for (final item in photosValue) {
        final url = item is Map ? _apiString(item['url']) : _apiString(item);
        if (url.isNotEmpty && !photoPaths.contains(url)) photoPaths.add(url);
      }
    }

    int conditionCount(String key) {
      final list = json['victim_conditions'];
      if (list is! List) return 0;
      for (final item in list) {
        if (item is Map && _apiString(item['condition']) == key) {
          return _storedCount(item['count']);
        }
      }
      return 0;
    }

    int groupCount(String key) {
      final list = json['vulnerable_groups'];
      if (list is! List) return 0;
      for (final item in list) {
        if (item is Map && _apiString(item['group']) == key) {
          return _storedCount(item['count']);
        }
      }
      return 0;
    }

    // Backend mengirim riwayat dari yang terbaru; dibalik jadi kronologis.
    final historyValue = json['status_history'];
    final chronological = historyValue is List
        ? historyValue
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
              .reversed
              .toList()
        : <Map<String, dynamic>>[];

    final statusHistory = <ReportStatusEvent>[];
    var previous = '';
    for (final row in chronological) {
      final label = statusLabel(row['status']);
      statusHistory.add(
        ReportStatusEvent(
          previousStatus: previous,
          newStatus: label,
          changedAt: _apiString(row['created_at']),
          note: _apiString(row['note']),
        ),
      );
      previous = label;
    }

    String firstAt(String rawStatus) {
      for (final row in chronological) {
        if (_apiString(row['status']).toLowerCase() == rawStatus) {
          return _apiString(row['created_at']);
        }
      }
      return '';
    }

    final category = json['category'];
    final address = _apiString(json['location_address']);
    final reportNumber = _apiString(json['report_number']);

    return ReportData(
      id: id,
      kind: category is Map ? _apiString(category['name']) : '',
      title: _apiString(json['title']),
      location: address,
      address: address,
      description: _apiString(json['description']),
      victims: int.tryParse(_apiString(json['victim_count'])) ?? 0,
      condition: _apiString(json['victim_condition']),
      needs: needs,
      eventDate: _apiEventDate(json['incident_date']),
      createdAt: _apiString(json['created_at']),
      status: statusLabel(json['status']),
      latitude: double.tryParse(_apiString(json['latitude'])),
      longitude: double.tryParse(_apiString(json['longitude'])),
      number: reportNumber.isNotEmpty
          ? reportNumber
          : 'LB${id.padLeft(6, '0')}',
      verifiedAt: firstAt('diverifikasi'),
      followedUpAt: firstAt('diproses'),
      completedAt: firstAt('selesai'),
      photoPaths: photoPaths,
      statusHistory: statusHistory,
      conditionGood: conditionCount('baik'),
      conditionMinorInjury: conditionCount('luka_ringan'),
      conditionModerateInjury: conditionCount('luka_sedang'),
      conditionSevereInjury: conditionCount('luka_berat'),
      conditionDeceased: conditionCount('meninggal'),
      conditionUnknown: conditionCount('belum_diketahui'),
      vulnerableChildren: groupCount('anak_anak'),
      vulnerableInfants: groupCount('bayi_balita'),
      vulnerableElderly: groupCount('lansia'),
      vulnerableDisabilities: groupCount('disabilitas'),
      vulnerablePregnant: groupCount('ibu_hamil'),
    );
  }

  ReportData withPhotoPaths(List<String> paths) => ReportData(
    id: id,
    kind: kind,
    location: location,
    victims: victims,
    condition: condition,
    needs: needs,
    description: description,
    number: number,
    title: title,
    address: address,
    eventDate: eventDate,
    eventTime: eventTime,
    createdAt: createdAt,
    status: status,
    latitude: latitude,
    longitude: longitude,
    verifiedAt: verifiedAt,
    followedUpAt: followedUpAt,
    completedAt: completedAt,
    photos: photos,
    photoPaths: List<String>.unmodifiable(paths),
    statusHistory: statusHistory,
    conditionGood: conditionGood,
    conditionMinorInjury: conditionMinorInjury,
    conditionModerateInjury: conditionModerateInjury,
    conditionSevereInjury: conditionSevereInjury,
    conditionDeceased: conditionDeceased,
    conditionUnknown: conditionUnknown,
    vulnerableChildren: vulnerableChildren,
    vulnerableInfants: vulnerableInfants,
    vulnerableElderly: vulnerableElderly,
    vulnerableDisabilities: vulnerableDisabilities,
    vulnerablePregnant: vulnerablePregnant,
  );

  ReportData asUnsyncedLocal() => ReportData(
    id: id,
    kind: kind,
    location: location,
    victims: victims,
    condition: condition,
    needs: needs,
    description: description,
    number: '',
    title: title,
    address: address,
    eventDate: eventDate,
    eventTime: eventTime,
    createdAt: createdAt,
    status: 'Belum terkirim',
    latitude: latitude,
    longitude: longitude,
    verifiedAt: '',
    followedUpAt: '',
    completedAt: '',
    photos: photos,
    photoPaths: photoPaths,
    statusHistory: statusHistory,
    conditionGood: conditionGood,
    conditionMinorInjury: conditionMinorInjury,
    conditionModerateInjury: conditionModerateInjury,
    conditionSevereInjury: conditionSevereInjury,
    conditionDeceased: conditionDeceased,
    conditionUnknown: conditionUnknown,
    vulnerableChildren: vulnerableChildren,
    vulnerableInfants: vulnerableInfants,
    vulnerableElderly: vulnerableElderly,
    vulnerableDisabilities: vulnerableDisabilities,
    vulnerablePregnant: vulnerablePregnant,
  );
}

int _storedCount(Object? value) {
  final count = int.tryParse(value?.toString() ?? '');
  return count == null || count < 0 ? 0 : count;
}

String _createdAtFromId(String? id) {
  final microseconds = int.tryParse(id ?? '');
  if (microseconds == null) return '';
  return DateTime.fromMicrosecondsSinceEpoch(microseconds).toIso8601String();
}

String _apiString(Object? value) => value?.toString() ?? '';

String _apiEventDate(Object? value) {
  final raw = _apiString(value);
  if (raw.isEmpty) return '';
  final date = DateTime.tryParse(raw);
  if (date == null) return raw;
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _apiEventTime(Object? value) {
  final raw = _apiString(value);
  if (raw.isEmpty) return '';
  final parts = raw.split(':');
  return parts.length >= 2 ? '${parts[0]}:${parts[1]}' : raw;
}

String _serverPhotoUrl(String path) {
  final value = path.trim();
  if (value.isEmpty) return '';
  final apiUri = Uri.parse(laporanApiUrl);
  final parsed = Uri.tryParse(value);
  if (parsed != null && parsed.hasScheme && parsed.host.isNotEmpty) {
    if (parsed.host == 'localhost' || parsed.host == '127.0.0.1') {
      return apiUri.replace(path: parsed.path).toString();
    }
    return value;
  }
  final relativePath = value
      .replaceFirst(RegExp(r'^/?storage/'), '')
      .replaceFirst(RegExp(r'^/?public/'), '');
  return apiUri.replace(path: '/storage/$relativePath').toString();
}

ImageProvider<Object> _reportImageProvider(String path) {
  final uri = Uri.tryParse(path);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return NetworkImage(api.laporanFotoUrl(path));
  }
  return FileImage(io.File(path));
}

Widget _reportPhotoError(String path, Object error, Widget placeholder) {
  final uri = Uri.tryParse(path);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    final url = api.laporanFotoUrl(path);
    debugPrint('FOTO GAGAL: $url -> $error'); // TODO hapus setelah foto beres.
  }
  return placeholder;
}

const String laporanApiUrl = api.laporanBencanaApiUrl;

Future<List<Map<String, dynamic>>> _ambilKategoriDariApi() async {
  final response = await http
      .get(
        Uri.parse('${api.apiBaseUrl}/disaster-categories'),
        headers: const {'Accept': 'application/json'},
      )
      .timeout(const Duration(seconds: 20));
  if (response.statusCode != 200) {
    throw Exception(
      'Gagal mengambil kategori bencana (HTTP ${response.statusCode}).',
    );
  }
  final decoded = jsonDecode(response.body);
  final data = decoded is Map ? decoded['data'] : null;
  final list = data is Map ? data['categories'] : null;
  if (list is! List) {
    throw Exception('Format respons kategori tidak sesuai.');
  }
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

String _normalisasi(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

Uri reportSubmissionUri({required bool isSos}) =>
    Uri.parse(isSos ? '$laporanApiUrl/sos' : laporanApiUrl);

Uri sosDetailsUri(String id) =>
    Uri.parse('$laporanApiUrl/${Uri.encodeComponent(id)}/sos-details');

Future<Map<String, dynamic>> kirimLaporanKeApi(
  ReportData report, {
  Set<int> acceptedStatusCodes = const {201},
  String? titleOverride,
  bool isSos = false,
}) async {
  if (report.description.trim().isEmpty) {
    throw ArgumentError('Keterangan laporan wajib diisi sebelum dikirim.');
  }
  if (report.latitude == null || report.longitude == null) {
    throw Exception('Titik lokasi belum dipilih. Pilih lokasi di peta dulu.');
  }

  final token = await AuthService().getSavedToken();
  if (token == null || token.isEmpty) {
    throw Exception('Sesi login tidak ditemukan. Silakan login ulang.');
  }

  final categories = await _ambilKategoriDariApi();
  final key = _normalisasi(report.kind);
  Map<String, dynamic>? category;
  for (final c in categories) {
    if (_normalisasi('${c['name']}') == key ||
        _normalisasi('${c['slug']}') == key) {
      category = c;
      break;
    }
  }
  if (category == null) {
    throw Exception(
      'Jenis bencana "${report.kind}" tidak cocok dengan kategori server: '
      '${categories.map((c) => c['name']).join(', ')}.',
    );
  }

  String tanggalIso(String value) {
    if (value.trim().isEmpty) return '';
    final parts = value.split('/');
    if (parts.length == 3) {
      return '${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}';
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw FormatException('Format tanggal tidak valid: $value');
    }
    return '${parsed.year.toString().padLeft(4, '0')}-'
        '${parsed.month.toString().padLeft(2, '0')}-'
        '${parsed.day.toString().padLeft(2, '0')}';
  }

  final request = http.MultipartRequest(
    'POST',
    reportSubmissionUri(isSos: isSos),
  );
  request.headers['Accept'] = 'application/json';
  request.headers['Authorization'] = 'Bearer $token';

  var title = titleOverride?.trim().isNotEmpty == true
      ? titleOverride!.trim()
      : '${report.kind} di ${report.location}';
  if (title.length > 255) title = title.substring(0, 255);

  request.fields['category_id'] = '${category['id']}';
  request.fields['title'] = title;
  request.fields['description'] = report.description.trim();
  request.fields['location_address'] = report.address.trim().isNotEmpty
      ? report.address.trim()
      : report.location;
  request.fields['latitude'] = report.latitude.toString();
  request.fields['longitude'] = report.longitude.toString();

  final tanggal = tanggalIso(report.eventDate);
  if (tanggal.isNotEmpty) request.fields['incident_date'] = tanggal;

  request.fields['victim_count'] = report.victims.toString();
  if (report.condition.trim().isNotEmpty) {
    request.fields['victim_condition'] = report.condition.trim();
  }

  final kondisi = <String, int>{
    'baik': report.conditionGood,
    'luka_ringan': report.conditionMinorInjury,
    'luka_sedang': report.conditionModerateInjury,
    'luka_berat': report.conditionSevereInjury,
    'meninggal': report.conditionDeceased,
    'belum_diketahui': report.conditionUnknown,
  };
  final totalKondisi = kondisi.values.fold<int>(0, (a, b) => a + b);
  if (totalKondisi > 0) {
    if (totalKondisi != report.victims) {
      throw Exception(
        'Jumlah rincian kondisi korban ($totalKondisi) harus sama dengan '
        'jumlah korban (${report.victims}).',
      );
    }
    kondisi.forEach((k, v) {
      request.fields['victim_conditions[$k]'] = '$v';
    });
  }

  final rentan = <String, int>{
    'anak_anak': report.vulnerableChildren,
    'bayi_balita': report.vulnerableInfants,
    'lansia': report.vulnerableElderly,
    'disabilitas': report.vulnerableDisabilities,
    'ibu_hamil': report.vulnerablePregnant,
  };
  rentan.forEach((k, v) {
    if (v > 0) request.fields['vulnerable_groups[$k]'] = '$v';
  });

  final needsList = report.needs.take(20).toList();
  for (var i = 0; i < needsList.length; i++) {
    request.fields['needs[$i]'] = needsList[i];
  }

  for (var i = 0; i < report.photos.length && i < 10; i++) {
    final bytes = report.photos[i];
    final isPng =
        bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;
    request.files.add(
      http.MultipartFile.fromBytes(
        'photos[]',
        bytes,
        filename: 'foto_${i + 1}.${isPng ? 'png' : 'jpg'}',
      ),
    );
  }

  final streamed = await request.send().timeout(const Duration(seconds: 60));
  final response = await http.Response.fromStream(streamed);

  if (response.statusCode == 401) {
    throw Exception('Sesi login habis. Silakan login ulang.');
  }

  dynamic decoded;
  try {
    decoded = jsonDecode(response.body);
  } on FormatException {
    throw Exception(
      'Respons server tidak berupa JSON (HTTP ${response.statusCode}).',
    );
  }

  if (!acceptedStatusCodes.contains(response.statusCode)) {
    final message = decoded is Map ? decoded['message']?.toString() : null;
    final errors = decoded is Map && decoded['errors'] is Map
        ? (decoded['errors'] as Map).values
              .expand((value) => value is List ? value : [value])
              .join('\n')
        : '';
    throw Exception(
      [
        if (message != null && message.isNotEmpty) message,
        if (errors.isNotEmpty) errors,
        if (message == null && errors.isEmpty)
          'Server menolak laporan (HTTP ${response.statusCode}).',
      ].join('\n'),
    );
  }

  final data = decoded is Map ? decoded['data'] : null;
  final rep = data is Map ? data['report'] : null;
  if (decoded is! Map || decoded['success'] != true || rep is! Map) {
    throw Exception('Format respons Laravel tidak sesuai.');
  }
  return Map<String, dynamic>.from(rep);
}

Future<Map<String, String>> _headerDenganToken() async {
  final token = await AuthService().getSavedToken();
  if (token == null || token.isEmpty) {
    throw Exception('Sesi login tidak ditemukan. Silakan login ulang.');
  }
  return {'Accept': 'application/json', 'Authorization': 'Bearer $token'};
}

Future<List<ReportData>> ambilLaporanDariApi() async {
  final headers = await _headerDenganToken();
  final reports = <ReportData>[];
  var page = 1;
  var lastPage = 1;

  do {
    final uri = Uri.parse(laporanApiUrl)
        .replace(queryParameters: {'page': '$page'});
    final response = await http
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 401) {
      throw Exception('Sesi login habis. Silakan login ulang.');
    }
    if (response.statusCode != 200) {
      throw Exception(
        'Server menolak permintaan riwayat (HTTP ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body);
    final data = decoded is Map ? decoded['data'] : null;
    final pagination = data is Map ? data['reports'] : null;
    if (decoded is! Map || decoded['success'] != true || pagination is! Map) {
      throw const FormatException(
        'Format respons riwayat Laravel tidak sesuai.',
      );
    }
    final rows = pagination['data'];
    if (rows is! List) {
      throw const FormatException(
        'Daftar laporan tidak ditemukan pada respons Laravel.',
      );
    }
    for (final row in rows) {
      if (row is Map) {
        reports.add(ReportData.fromApiJson(Map<String, dynamic>.from(row)));
      }
    }
    lastPage = int.tryParse(_apiString(pagination['last_page'])) ?? page;
    page++;
  } while (page <= lastPage);

  return reports;
}

Future<ReportData> ambilDetailLaporanDariApi(String id) async {
  final headers = await _headerDenganToken();
  final uri = Uri.parse('$laporanApiUrl/${Uri.encodeComponent(id)}');
  final response = await http
      .get(uri, headers: headers)
      .timeout(const Duration(seconds: 20));
  if (response.statusCode == 401) {
    throw Exception('Sesi login habis. Silakan login ulang.');
  }
  if (response.statusCode != 200) {
    String? message;
    try {
      final errorBody = jsonDecode(response.body);
      if (errorBody is Map) message = errorBody['message']?.toString();
    } on FormatException {
      // Gunakan status HTTP jika server tidak mengirim JSON.
    }
    throw Exception(
      message ??
          'Server menolak permintaan detail (HTTP ${response.statusCode}).',
    );
  }

  final decoded = jsonDecode(response.body);
  final data = decoded is Map ? decoded['data'] : null;
  final rep = data is Map ? data['report'] : null;
  if (decoded is! Map || decoded['success'] != true || rep is! Map) {
    throw const FormatException('Format respons detail Laravel tidak sesuai.');
  }
  final report = Map<String, dynamic>.from(rep);
  if (_apiString(report['id']) != id) {
    throw const FormatException('ID laporan pada respons tidak cocok.');
  }
  return ReportData.fromApiJson(report);
}

class ReportWizard extends StatefulWidget {
  const ReportWizard({super.key, required this.onSubmit, this.onViewMap});
  final ValueChanged<ReportData> onSubmit;
  final ValueChanged<ReportData>? onViewMap;
  @override
  State<ReportWizard> createState() => _ReportWizardState();
}

class _ReportWizardState extends State<ReportWizard> {
  static const String _step2IconDirectory = 'assets/icons/lapor_bencana/';

  int step = 0;
  String? kind;
  int conditionGood = 0;
  int conditionMinorInjury = 0;
  int conditionModerateInjury = 0;
  int conditionSevereInjury = 0;
  int conditionDeceased = 0;
  int conditionUnknown = 0;
  int vulnerableChildren = 0;
  int vulnerableInfants = 0;
  int vulnerableElderly = 0;
  int vulnerableDisabilities = 0;
  int vulnerablePregnant = 0;
  LatLng selectedPoint = const LatLng(-0.9492, 100.3543);
  bool hasConfirmedPoint = false;
  final imagePicker = ImagePicker();
  final photos = <Uint8List>[];
  final location = TextEditingController();
  final address = TextEditingController();
  final victims = TextEditingController();
  final description = TextEditingController();
  final needs = <String>{};
  final kinds = const [
    'Gempa Bumi',
    'Banjir',
    'Letusan Gunung Api',
    'Tanah Longsor',
    'Angin Puting Beliung',
    'Kebakaran Hutan/Lahan',
    'Cuaca Ekstrem',
    'Lainnya',
  ];
  final options = [
    'Evakuasi',
    'Makanan',
    'Air',
    'Obat-obatan',
    'Tempat tinggal sementara',
    'Lainnya',
  ];
  DateTime? eventDate;
  TimeOfDay? eventTime;
  bool isLocating = false;
  bool isSubmitting = false;
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  int get totalConditionCount =>
      conditionGood +
      conditionMinorInjury +
      conditionModerateInjury +
      conditionSevereInjury +
      conditionDeceased +
      conditionUnknown;

  String get conditionSummary => [
    'Baik: $conditionGood',
    'Luka ringan: $conditionMinorInjury',
    'Luka sedang: $conditionModerateInjury',
    'Luka berat: $conditionSevereInjury',
    'Meninggal: $conditionDeceased',
    'Belum diketahui: $conditionUnknown',
  ].join(', ');

  @override
  void dispose() {
    location.dispose();
    address.dispose();
    victims.dispose();
    description.dispose();
    super.dispose();
  }

  String get formattedDate {
    final date = eventDate;
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String get formattedTime {
    final time = eventTime;
    if (time == null) return '';
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> submit() async {
    if (isSubmitting) return;
    if (description.text.trim().isEmpty) {
      _message(
        context,
        'Keterangan belum diisi',
        'Tuliskan keterangan kondisi, dampak, atau bantuan yang dibutuhkan sebelum mengirim laporan.',
      );
      return;
    }

    final victimCount = int.tryParse(victims.text.trim());
    if (victimCount == null || victimCount < 0) {
      _message(
        context,
        'Jumlah korban belum valid',
        'Masukkan jumlah korban berupa angka nol atau lebih.',
      );
      return;
    }
    if (totalConditionCount != victimCount) {
      _message(
        context,
        'Data kondisi belum lengkap',
        'Jumlah kondisi korban harus sama dengan total terdampak.',
      );
      return;
    }
    if (needs.isEmpty) {
      _message(
        context,
        'Kebutuhan korban belum dipilih',
        'Pilih setidaknya satu kebutuhan korban.',
      );
      return;
    }
    if (photos.isEmpty) {
      _message(
        context,
        'Foto belum ditambahkan',
        'Tambahkan minimal satu foto kejadian sebelum mengirim laporan.',
      );
      return;
    }
    if (kind == null) {
      _message(
        context,
        'Jenis bencana belum dipilih',
        'Pilih jenis bencana terlebih dahulu.',
      );
      return;
    }
    setState(() => isSubmitting = true);
    final r = ReportData(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      kind: kind!,
      location: location.text,
      victims: victimCount,
      condition: conditionSummary,
      conditionGood: conditionGood,
      conditionMinorInjury: conditionMinorInjury,
      conditionModerateInjury: conditionModerateInjury,
      conditionSevereInjury: conditionSevereInjury,
      conditionDeceased: conditionDeceased,
      conditionUnknown: conditionUnknown,
      vulnerableChildren: vulnerableChildren,
      vulnerableInfants: vulnerableInfants,
      vulnerableElderly: vulnerableElderly,
      vulnerableDisabilities: vulnerableDisabilities,
      vulnerablePregnant: vulnerablePregnant,
      needs: needs.toList(),
      description: description.text.trim(),
      address: address.text,
      eventDate: formattedDate,
      eventTime: formattedTime,
      createdAt: DateTime.now().toIso8601String(),
      status: 'Belum terkirim',
      latitude: hasConfirmedPoint ? selectedPoint.latitude : null,
      longitude: hasConfirmedPoint ? selectedPoint.longitude : null,
      photos: List<Uint8List>.unmodifiable(photos),
      number: '',
    );
    try {
      // Kirim data dan foto ke Laravel terlebih dahulu.
      final serverData = await kirimLaporanKeApi(r);
      final serverId = serverData['id']?.toString();
      if (serverId == null || serverId.isEmpty) {
        throw Exception('Server tidak mengembalikan ID laporan.');
      }

      final uploadedReport = ReportData(
        id: serverId,
        kind: r.kind,
        location: r.location,
        address: r.address,
        victims: r.victims,
        condition: r.condition,
        conditionGood: r.conditionGood,
        conditionMinorInjury: r.conditionMinorInjury,
        conditionModerateInjury: r.conditionModerateInjury,
        conditionSevereInjury: r.conditionSevereInjury,
        conditionDeceased: r.conditionDeceased,
        conditionUnknown: r.conditionUnknown,
        vulnerableChildren: r.vulnerableChildren,
        vulnerableInfants: r.vulnerableInfants,
        vulnerableElderly: r.vulnerableElderly,
        vulnerableDisabilities: r.vulnerableDisabilities,
        vulnerablePregnant: r.vulnerablePregnant,
        needs: r.needs,
        description: r.description,
        number: 'LB${serverId.padLeft(6, '0')}',
        title: serverData['judul']?.toString() ?? '${r.kind} di ${r.location}',
        eventDate: r.eventDate,
        eventTime: r.eventTime,
        createdAt:
            serverData['created_at']?.toString() ??
            DateTime.now().toIso8601String(),
        status: serverData['status']?.toString() ?? 'menunggu',
        latitude: r.latitude,
        longitude: r.longitude,
        photos: r.photos,
      );

      // Simpan salinan lokal. Jika penyimpanan lokal gagal, server tetap
      // menjadi sumber kebenaran karena laporan sudah diterima Laravel.
      ReportData reportForSuccess = uploadedReport;
      try {
        reportForSuccess = await _ReportStorage.save(uploadedReport);
      } catch (_) {
        // Pengiriman ke server sudah berhasil; jangan menyebutnya gagal.
      }

      widget.onSubmit(reportForSuccess);
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ReportSuccessPage(
            report: reportForSuccess,
            onViewMap: widget.onViewMap,
          ),
        ),
      );
    } catch (error) {
      // Jika server tidak dapat menerima laporan, simpan sebagai lokal.
      var localSaved = false;
      try {
        final localReport = await _ReportStorage.save(r.asUnsyncedLocal());
        widget.onSubmit(localReport);
        localSaved = true;
      } catch (_) {
        // Formulir tetap terbuka agar pengguna tidak kehilangan input.
      }

      if (!mounted) return;
      setState(() => isSubmitting = false);
      await _message(
        context,
        'Laporan gagal dikirim',
        '${localSaved ? 'Laporan disimpan di perangkat dengan status Belum terkirim.' : 'Laporan belum berhasil disimpan. Data masih berada di formulir.'}\n\nPenyebab: $error',
      );
    }
  }

  Future<void> pickPhotos({required bool useCamera}) async {
    if (photos.length >= 5) {
      _message(
        context,
        'Batas foto tercapai',
        'Maksimal lima foto untuk satu laporan.',
      );
      return;
    }
    try {
      final selected = useCamera
          ? await imagePicker.pickImage(
              source: ImageSource.camera,
              maxWidth: 1800,
              imageQuality: 85,
            )
          : null;
      final galleryImages = useCamera
          ? <XFile>[]
          : await imagePicker.pickMultiImage(maxWidth: 1800, imageQuality: 85);
      final chosenImages = useCamera
          ? (selected == null ? <XFile>[] : <XFile>[selected])
          : galleryImages;
      if (!mounted || chosenImages.isEmpty) return;
      final remaining = 5 - photos.length;
      final chosen = chosenImages.take(remaining).toList();
      final accepted = <Uint8List>[];
      var oversized = 0;
      var unsupported = 0;
      for (final image in chosen) {
        final mimeType = image.mimeType?.toLowerCase();
        final fileName = image.name.isNotEmpty ? image.name : image.path;
        final isSupported =
            mimeType == 'image/jpeg' ||
            mimeType == 'image/png' ||
            RegExp(r'\.(jpe?g|png)$', caseSensitive: false).hasMatch(fileName);
        if (!isSupported) {
          unsupported++;
          continue;
        }
        final bytes = await image.readAsBytes();
        if (bytes.lengthInBytes > maxPhotoBytes) {
          oversized++;
        } else {
          accepted.add(bytes);
        }
      }
      if (!mounted) return;
      setState(() => photos.addAll(accepted));
      if (chosenImages.length > remaining) {
        _message(
          context,
          'Maksimal lima foto',
          'Sebagian foto tidak ditambahkan karena batas lima foto sudah tercapai.',
        );
      } else if (unsupported > 0 && oversized > 0) {
        _message(
          context,
          'Sebagian foto dilewati',
          '$unsupported foto harus JPG/PNG dan $oversized foto melebihi batas 5 MB.',
        );
      } else if (unsupported > 0) {
        _message(
          context,
          'Format foto tidak didukung',
          'Pilih foto berformat JPG atau PNG.',
        );
      } else if (oversized > 0) {
        _message(
          context,
          'Ukuran foto terlalu besar',
          'Foto yang melebihi 5 MB tidak ditambahkan.',
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        if (!kIsWeb &&
            useCamera &&
            (error.code.contains('camera') ||
                error.code.contains('permission'))) {
          await _permissionSettingsPrompt(
            context,
            title: 'Izin kamera diperlukan',
            message: 'Izinkan akses kamera di pengaturan perangkat agar foto dapat diambil.',
          );
        } else {
          _message(context, 'Foto', 'Foto tidak dapat dipilih saat ini.');
        }
      }
    }
  }

  Future<void> showPhotoSources() async {
    final useCamera = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: blue),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: blue),
              title: const Text('Ambil dengan Kamera'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (useCamera != null && mounted) {
      await pickPhotos(useCamera: useCamera);
    }
  }

  Future<void> useCurrentLocation() async {
    if (isLocating) return;
    setState(() => isLocating = true);
    try {
      if (!await geo.Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          _message(
            context,
            'Lokasi belum aktif',
            'Aktifkan layanan lokasi pada perangkat lalu coba lagi.',
          );
        }
        return;
      }
      var permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
      }
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        if (mounted) {
          if (kIsWeb) {
            _message(
              context,
              'Izin lokasi diperlukan',
              'Izinkan akses lokasi agar koordinat kejadian dapat diisi.',
            );
          } else {
            await _permissionSettingsPrompt(
              context,
              title: 'Izin lokasi diperlukan',
              message: 'Izinkan akses lokasi di pengaturan perangkat agar koordinat kejadian dapat diisi.',
            );
          }
        }
        return;
      }
      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        selectedPoint = point;
        hasConfirmedPoint = true;
        location.text =
            '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}';
      });
    } catch (_) {
      if (mounted) {
        _message(
          context,
          'Lokasi tidak tersedia',
          'Periksa GPS dan koneksi perangkat, lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => isLocating = false);
    }
  }

  Future<void> chooseEventDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: eventDate?.isAfter(now) == true ? now : eventDate ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context)
            .copyWith(colorScheme: ColorScheme.fromSeed(seedColor: blue)),
        child: child!,
      ),
    );
    if (date != null && mounted) setState(() => eventDate = date);
  }

  Future<void> chooseEventTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: eventTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context)
            .copyWith(colorScheme: ColorScheme.fromSeed(seedColor: blue)),
        child: child!,
      ),
    );
    if (time != null && mounted) setState(() => eventTime = time);
  }

  void selectMapPoint(LatLng point) {
    setState(() {
      selectedPoint = point;
      hasConfirmedPoint = true;
      location.text =
          '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
    });
  }

  Widget _progressIndicator() {
    const labels = ['Lokasi & Jenis', 'Data Korban', 'Foto & Keterangan'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      child: Column(
        children: [
          Row(
            children: [
              for (var index = 0; index < labels.length; index++)
                Expanded(
                  child: Text(
                    labels[index],
                    textAlign: index == 0
                        ? TextAlign.left
                        : index == labels.length - 1
                        ? TextAlign.right
                        : TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: index <= step ? blue : muted,
                      fontSize: 10,
                      fontWeight: index == step
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Langkah ${step + 1} dari 3',
                style: const TextStyle(
                  color: navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${((step + 1) / 3 * 100).round()}%',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (step + 1) / 3,
              minHeight: 6,
              backgroundColor: line,
              color: blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: navy,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        subtitle,
        style: const TextStyle(color: muted, fontSize: 13, height: 1.4),
      ),
    ],
  );

  Widget _label(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      title,
      style: const TextStyle(
        color: navy,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  InputDecoration _decoration(String hint, {IconData? icon}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: muted, fontSize: 13),
    prefixIcon: icon == null ? null : Icon(icon, color: blue, size: 20),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: blue, width: 1.4),
    ),
  );

  Widget _locationMap() => ClipRRect(
    borderRadius: BorderRadius.circular(15),
    child: SizedBox(
      height: 185,
      child: Stack(
        children: [
          FlutterMap(
            key: ValueKey(selectedPoint),
            options: MapOptions(
              initialCenter: selectedPoint,
              initialZoom: 13,
              onTap: (_, point) => selectMapPoint(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lapor_bencana_app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: selectedPoint,
                    width: 38,
                    height: 38,
                    child: const Icon(
                      Icons.location_pin,
                      color: blue,
                      size: 38,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            right: 6,
            bottom: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              color: Colors.white.withValues(alpha: 0.9),
              child: const Text(
                'Â© OpenStreetMap contributors',
                style: TextStyle(fontSize: 9, color: navy),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _photoGrid() => LayoutBuilder(
    builder: (context, constraints) {
      final photoHeight = (constraints.maxWidth * 0.58)
          .clamp(190.0, 300.0)
          .toDouble();
      return Column(
        children: [
          for (var i = 0; i < photos.length; i++) ...[
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              child: SizedBox(
                width: double.infinity,
                height: photoHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Image.memory(
                            photos[i],
                            key: ValueKey<int>(photos[i].hashCode),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: photoHeight,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: Tooltip(
                          message: 'Hapus foto',
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => setState(() => photos.removeAt(i)),
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (photos.length < 5)
            SizedBox(
              width: double.infinity,
              height: photos.isEmpty ? 150 : 108,
              child: Material(
                color: paleBlue.withValues(alpha: 0.32),
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  onTap: showPhotoSources,
                  borderRadius: BorderRadius.circular(15),
                  child: CustomPaint(
                    painter: _DashedBorderPainter(
                      color: blue.withValues(alpha: 0.5),
                      radius: 15,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          photos.isEmpty
                              ? Icons.add_a_photo_outlined
                              : Icons.add_photo_alternate_outlined,
                          color: blue,
                          size: photos.isEmpty ? 36 : 28,
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Tambah Foto',
                          style: TextStyle(
                            color: blue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Format: JPG, PNG (Maks. 5 MB)',
                          style: TextStyle(color: muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Future<void> nextStep() async {
    if (step == 0 && kind == null) {
      _message(
        context,
        'Pilih jenis bencana',
        'Pilih salah satu jenis bencana untuk melanjutkan.',
      );
      return;
    }
    if (step == 0 && location.text.trim().isEmpty) {
      _message(
        context,
        'Lokasi belum diisi',
        'Pilih titik peta, gunakan lokasi saat ini, atau isi lokasi kejadian.',
      );
      return;
    }
    if (step == 0 && address.text.trim().isEmpty) {
      _message(
        context,
        'Alamat belum diisi',
        'Masukkan alamat lengkap kejadian.',
      );
      return;
    }
    if (step == 1) {
      final victimCount = int.tryParse(victims.text.trim());
      if (victimCount == null || victimCount < 0) {
        _message(
          context,
          'Jumlah korban belum valid',
          'Masukkan jumlah korban berupa angka nol atau lebih.',
        );
        return;
      }
      if (totalConditionCount != victimCount) {
        _message(
          context,
          'Data kondisi belum lengkap',
          'Jumlah kondisi korban harus sama dengan total terdampak.',
        );
        return;
      }
      if (needs.isEmpty) {
        _message(
          context,
          'Kebutuhan korban belum dipilih',
          'Pilih setidaknya satu kebutuhan korban.',
        );
        return;
      }
    }
    if (step < 2 && mounted) setState(() => step++);
  }

  Widget _dateTimeButton(
    String label,
    String value,
    IconData icon,
    VoidCallback onTap,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(label),
      SizedBox(
        height: 50,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, color: blue, size: 18),
          label: Text(value, style: const TextStyle(color: navy, fontSize: 13)),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            side: const BorderSide(color: line),
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 9),
          ),
        ),
      ),
    ],
  );

  Widget _stepperButton(
    IconData icon,
    VoidCallback? onPressed, {
    bool large = false,
  }) {
    final size = large ? 44.0 : 36.0;
    return SizedBox(
      width: size,
      height: size,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size(size, size),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: blue,
          backgroundColor: Colors.white,
          side: const BorderSide(color: line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Icon(icon, size: large ? 20 : 17),
      ),
    );
  }

  Widget _step2Icon(String name, {required double size}) => Image.asset(
    '$_step2IconDirectory$name.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
  );

  Widget _counterControls(int value, ValueChanged<int> onChanged) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _stepperButton(
        Icons.remove_rounded,
        value > 0 ? () => onChanged(value - 1) : null,
      ),
      SizedBox(
        width: 34,
        child: Text(
          '$value',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: navy,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      _stepperButton(Icons.add_rounded, () => onChanged(value + 1)),
    ],
  );

  Widget _conditionCard({
    required String label,
    required int value,
    required String iconAsset,
    required ValueChanged<int> onChanged,
  }) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: line),
      boxShadow: [
        BoxShadow(
          color: navy.withValues(alpha: 0.035),
          blurRadius: 7,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _step2Icon(iconAsset, size: 38),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.center,
          child: _counterControls(value, onChanged),
        ),
      ],
    ),
  );

  Widget _vulnerableCard({
    required String label,
    required int value,
    required String iconAsset,
    required ValueChanged<int> onChanged,
  }) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _step2Icon(iconAsset, size: 40),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: navy,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        _counterControls(value, onChanged),
      ],
    ),
  );

  String _needLabel(String value) => switch (value) {
    'Air' => 'Air bersih',
    'Tempat tinggal sementara' => 'Tempat tinggal\nsementara',
    _ => value,
  };

  String _needIconAsset(String value) => switch (value) {
    'Evakuasi' => 'evakuasi',
    'Makanan' => 'makanan',
    'Air' => 'air_bersih',
    'Obat-obatan' => 'obat_obatan',
    'Tempat tinggal sementara' => 'tempat_tinggal_sementara',
    _ => 'lainnya',
  };

  void _setVictimCount(int value) {
    final safeValue = value < 0 ? 0 : value;
    victims.value = TextEditingValue(
      text: '$safeValue',
      selection: TextSelection.collapsed(offset: '$safeValue'.length),
    );
    setState(() {});
  }

  Widget _disasterInfoLine(
    String iconAsset,
    String value, {
    required Color color,
    bool small = false,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _step2Icon(iconAsset, size: small ? 16 : 19),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: small ? 10 : 11,
            height: 1.3,
          ),
        ),
      ),
    ],
  );

  Widget _stageOneContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(
        'Lokasi dan Jenis Bencana',
        'Tentukan jenis bencana dan titik kejadian yang ingin dilaporkan.',
      ),
      const SizedBox(height: 16),
      _label('Jenis bencana'),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: kinds.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisExtent: 142,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemBuilder: (context, index) {
          final value = kinds[index];
          return _DisasterTypeCard(
            label: value,
            selected: kind == value,
            imageAsset: _disasterImage(value),
            onTap: () => setState(() => kind = value),
          );
        },
      ),
      const SizedBox(height: 18),
      _label('Lokasi kejadian'),
      TextField(
        key: const ValueKey('report-location-input'),
        controller: location,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(color: navy, fontSize: 14),
        decoration: _decoration(
          'Pilih titik pada peta atau masukkan lokasi',
          icon: Icons.location_on_outlined,
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: isLocating ? null : useCurrentLocation,
          icon: isLocating
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location_rounded, size: 18),
          label: Text(isLocating ? 'Mencari lokasi...' : 'Gunakan Lokasi Saya'),
          style: OutlinedButton.styleFrom(
            foregroundColor: blue,
            side: const BorderSide(color: line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      _locationMap(),
      const SizedBox(height: 5),
      const Text(
        'Ketuk peta untuk menentukan titik kejadian.',
        style: TextStyle(color: muted, fontSize: 11),
      ),
      const SizedBox(height: 13),
      _label('Alamat lengkap'),
      TextField(
        key: const ValueKey('report-address-input'),
        controller: address,
        minLines: 2,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: _decoration(
          'Nama jalan, nomor, kelurahan, kecamatan',
          icon: Icons.home_work_outlined,
        ),
      ),
      const SizedBox(height: 13),
      Row(
        children: [
          Expanded(
            child: _dateTimeButton(
              'Tanggal kejadian',
              formattedDate.isEmpty ? 'Pilih tanggal' : formattedDate,
              Icons.calendar_month_outlined,
              chooseEventDate,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _dateTimeButton(
              'Waktu kejadian',
              formattedTime.isEmpty ? 'Pilih waktu' : formattedTime,
              Icons.schedule_outlined,
              chooseEventTime,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _stageTwoContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: paleBlue,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Center(child: _step2Icon('kondisi_header', size: 38)),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data Korban dan Kondisi',
                  style: TextStyle(
                    color: navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Lengkapi informasi korban dan bantuan yang dibutuhkan.',
                  style: TextStyle(color: muted, fontSize: 12, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 17),
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: paleBlue,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: blue.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: kind == 'Gempa Bumi'
                        ? _step2Icon('gempa_bumi', size: 38)
                        : const Icon(
                            Icons.warning_amber_rounded,
                            color: blue,
                            size: 20,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    kind ?? 'Jenis bencana',
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
            if (location.text.trim().isNotEmpty ||
                address.text.trim().isNotEmpty ||
                hasConfirmedPoint) ...[
              const SizedBox(height: 10),
              if (location.text.trim().isNotEmpty)
                _disasterInfoLine('lokasi', location.text.trim(), color: navy),
              if (address.text.trim().isNotEmpty) ...[
                const SizedBox(height: 5),
                _disasterInfoLine('lokasi', address.text.trim(), color: muted),
              ],
              if (hasConfirmedPoint) ...[
                const SizedBox(height: 5),
                _disasterInfoLine(
                  'koordinat',
                  '${selectedPoint.latitude.toStringAsFixed(6)}, ${selectedPoint.longitude.toStringAsFixed(6)}',
                  color: muted,
                  small: true,
                ),
              ],
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: line),
          boxShadow: [
            BoxShadow(
              color: navy.withValues(alpha: 0.035),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: paleBlue,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: _step2Icon('jumlah_orang_terdampak', size: 44),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Jumlah orang terdampak',
                    style: TextStyle(
                      color: navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _stepperButton(
                    Icons.remove_rounded,
                    () => _setVictimCount(
                      (int.tryParse(victims.text.trim()) ?? 0) - 1,
                    ),
                    large: true,
                  ),
                  SizedBox(
                    width: 64,
                    child: TextField(
                      key: const ValueKey('report-victims-input'),
                      controller: victims,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        color: navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: const InputDecoration(
                        hintText: '0',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  _stepperButton(
                    Icons.add_rounded,
                    () => _setVictimCount(
                      (int.tryParse(victims.text.trim()) ?? 0) + 1,
                    ),
                    large: true,
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'orang',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: paleBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: _step2Icon('kondisi_header', size: 34)),
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Text(
              'Kondisi orang terdampak',
              style: TextStyle(
                color: navy,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Tooltip(
            message: 'Rincian kondisi seluruh orang harus sama dengan jumlah terdampak.',
            child: Icon(Icons.info_outline_rounded, color: muted, size: 19),
          ),
        ],
      ),
      const SizedBox(height: 4),
      const Padding(
        padding: EdgeInsets.only(left: 45),
        child: Text(
          'Masukkan jumlah orang pada setiap kondisi. Total harus sama dengan jumlah terdampak.',
          style: TextStyle(color: muted, fontSize: 11, height: 1.35),
        ),
      ),
      const SizedBox(height: 10),
      GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisExtent: 102,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        children: [
          _conditionCard(
            label: 'Kondisi baik',
            value: conditionGood,
            iconAsset: 'kondisi_baik',
            onChanged: (value) => setState(() => conditionGood = value),
          ),
          _conditionCard(
            label: 'Luka ringan',
            value: conditionMinorInjury,
            iconAsset: 'luka_ringan',
            onChanged: (value) => setState(() => conditionMinorInjury = value),
          ),
          _conditionCard(
            label: 'Luka sedang',
            value: conditionModerateInjury,
            iconAsset: 'luka_sedang',
            onChanged: (value) =>
                setState(() => conditionModerateInjury = value),
          ),
          _conditionCard(
            label: 'Luka berat',
            value: conditionSevereInjury,
            iconAsset: 'luka_berat',
            onChanged: (value) => setState(() => conditionSevereInjury = value),
          ),
          _conditionCard(
            label: 'Meninggal',
            value: conditionDeceased,
            iconAsset: 'meninggal',
            onChanged: (value) => setState(() => conditionDeceased = value),
          ),
          _conditionCard(
            label: 'Belum diketahui',
            value: conditionUnknown,
            iconAsset: 'belum_diketahui',
            onChanged: (value) => setState(() => conditionUnknown = value),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Builder(
        builder: (context) {
          final victimCount = int.tryParse(victims.text.trim()) ?? 0;
          final isComplete = totalConditionCount == victimCount;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isComplete
                  ? const Color(0xFFEAF6EE)
                  : const Color(0xFFFFF5DF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                _step2Icon(
                  isComplete ? 'total_valid' : 'total_warning',
                  size: 26,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Total terdata: $totalConditionCount dari $victimCount orang',
                    style: TextStyle(
                      color: isComplete
                          ? const Color(0xFF237647)
                          : const Color(0xFF9B6500),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: line),
          boxShadow: [
            BoxShadow(
              color: navy.withValues(alpha: 0.035),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _step2Icon('jumlah_orang_terdampak', size: 38),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Kelompok Rentan (Opsional)',
                    style: TextStyle(
                      color: navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            const Text(
              'Jumlah tidak harus sama dengan jumlah terdampak karena satu orang dapat termasuk lebih dari satu kategori.',
              style: TextStyle(color: muted, fontSize: 11, height: 1.35),
            ),
            const SizedBox(height: 11),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 480 ? 3 : 2;
                final cardWidth =
                    (constraints.maxWidth - (columns - 1) * 10) / columns;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _vulnerableCard(
                        label: 'Anak-anak',
                        value: vulnerableChildren,
                        iconAsset: 'anak_anak',
                        onChanged: (value) =>
                            setState(() => vulnerableChildren = value),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _vulnerableCard(
                        label: 'Bayi/Balita',
                        value: vulnerableInfants,
                        iconAsset: 'bayi_balita',
                        onChanged: (value) =>
                            setState(() => vulnerableInfants = value),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _vulnerableCard(
                        label: 'Lansia',
                        value: vulnerableElderly,
                        iconAsset: 'lansia',
                        onChanged: (value) =>
                            setState(() => vulnerableElderly = value),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _vulnerableCard(
                        label: 'Penyandang disabilitas',
                        value: vulnerableDisabilities,
                        iconAsset: 'penyandang_disabilitas',
                        onChanged: (value) =>
                            setState(() => vulnerableDisabilities = value),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _vulnerableCard(
                        label: 'Ibu hamil',
                        value: vulnerablePregnant,
                        iconAsset: 'ibu_hamil',
                        onChanged: (value) =>
                            setState(() => vulnerablePregnant = value),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 13),
      Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: blue.withValues(alpha: 0.35)),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            childrenPadding: const EdgeInsets.fromLTRB(52, 0, 12, 12),
            leading: _step2Icon('tambah_detail_korban', size: 38),
            title: const Text(
              'Tambahkan Detail Korban (Opsional)',
              style: TextStyle(
                color: navy,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: const [
              Text(
                'Detail per orang tidak wajib. Anda tetap dapat melanjutkan dengan jumlah kondisi di atas.',
                style: TextStyle(color: muted, fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),
      _label('Kebutuhan bantuan'),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 500 ? 3 : 2;
          final cardWidth =
              (constraints.maxWidth - (columns - 1) * 10) / columns;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: options.map((option) {
              final selected = needs.contains(option);
              return SizedBox(
                width: cardWidth,
                height: 88,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(
                      () => selected ? needs.remove(option) : needs.add(option),
                    ),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? paleBlue : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selected ? blue : line),
                      ),
                      child: Row(
                        children: [
                          _step2Icon(_needIconAsset(option), size: 36),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              _needLabel(option),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: selected ? navy : muted,
                                fontSize: 10,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                height: 1.2,
                              ),
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded,
                            color: selected ? blue : line,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    ],
  );

  Widget _stageThreeContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(
        'Foto dan Keterangan',
        'Tambahkan foto dan penjelasan kondisi bencana di lokasi.',
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: line),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A073B70),
              blurRadius: 12,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Foto kondisi bencana',
                    style: TextStyle(color: navy, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${photos.length}/5',
                  style: const TextStyle(
                    color: blue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _photoGrid(),
            const SizedBox(height: 8),
            const Text(
              'Format JPG/PNG, maksimal lima foto dan 5 MB per foto.',
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      _label('Keterangan'),
      TextField(
        key: const ValueKey('report-description-input'),
        controller: description,
        minLines: 4,
        maxLines: 6,
        maxLength: 500,
        maxLengthEnforcement: MaxLengthEnforcement.enforced,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => setState(() {}),
        decoration: _decoration(
          'Jelaskan kondisi, dampak, dan bantuan yang paling dibutuhkan...',
        ).copyWith(counterText: '${description.text.length}/500'),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    appBar: AppBar(
      centerTitle: true,
      title: const Text('Lapor Bencana'),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: navy,
      ),
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        tooltip: 'Kembali',
        icon: const Icon(Icons.arrow_back, color: navy),
        onPressed: isSubmitting
            ? null
            : () {
                if (step > 0) {
                  setState(() => step--);
                } else {
                  Navigator.pop(context);
                }
              },
      ),
    ),
    body: PopScope(
      canPop: step == 0 && !isSubmitting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !isSubmitting && step > 0) setState(() => step--);
      },
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            _progressIndicator(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                children: [
                  if (step == 0) _stageOneContent(),
                  if (step == 1) _stageTwoContent(),
                  if (step == 2) _stageThreeContent(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Row(
                children: [
                  if (step > 0) ...[
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: isSubmitting
                              ? null
                              : () => setState(() => step--),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: blue,
                            backgroundColor: paleBlue,
                            side: const BorderSide(color: paleBlue),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: const Text(
                            'Kembali',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: isSubmitting
                            ? null
                            : (step < 2 ? nextStep : submit),
                        icon: isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                step == 2
                                    ? Icons.send_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                        label: Text(
                          isSubmitting
                              ? 'Mengirim...'
                              : (step == 2 ? 'Kirim Laporan' : 'Selanjutnya'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String _disasterImage(String label) => switch (label) {
  'Gempa Bumi' => 'assets/images/icon_gempa.png',
  'Banjir' => 'assets/images/icon_banjir.png',
  'Letusan Gunung Api' => 'assets/images/icon_gunung_api.png',
  'Tanah Longsor' => 'assets/images/icon_tanah_longsor.png',
  'Angin Puting Beliung' => 'assets/images/icon_puting_beliung.png',
  'Kebakaran Hutan/Lahan' => 'assets/images/icon_kebakaran_hutan.png',
  'Cuaca Ekstrem' => 'assets/images/icon_cuaca_ekstrem.png',
  _ => 'assets/images/icon_lainnya.png',
};

class _DisasterTypeCard extends StatefulWidget {
  const _DisasterTypeCard({
    required this.label,
    required this.selected,
    required this.imageAsset,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String imageAsset;
  final VoidCallback onTap;

  @override
  State<_DisasterTypeCard> createState() => _DisasterTypeCardState();
}

class _DisasterTypeCardState extends State<_DisasterTypeCard> {
  bool isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: widget.selected ? paleBlue : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (value) => setState(() => isPressed = value),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedScale(
          scale: isPressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              border: Border.all(
                color: widget.selected ? blue : line,
                width: widget.selected ? 1.8 : 1,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutBack,
                    builder: (context, value, child) => Transform.translate(
                      offset: Offset(0, (1 - value) * 3),
                      child: child,
                    ),
                    child: Image.asset(
                      widget.imageAsset,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.broken_image_outlined,
                        color: muted,
                        size: 34,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 32,
                  child: Center(
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: navy,
                        fontSize: 11,
                        height: 1.05,
                        fontWeight: widget.selected
                            ? FontWeight.bold
                            : FontWeight.w600,
                      ),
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

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 7).clamp(0.0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}

class ReportSuccessPage extends StatelessWidget {
  const ReportSuccessPage({super.key, required this.report, this.onViewMap});
  final ReportData report;
  final ValueChanged<ReportData>? onViewMap;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 44),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDDF5E7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF169B62),
                    size: 62,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Laporan Berhasil Terkirim',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Terima kasih. Laporan Anda akan segera diverifikasi oleh petugas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, height: 1.5),
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: paleBlue,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Nomor Laporan',
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.number,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: navy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportDetailPage(
                          report: report,
                          onViewMap: onViewMap == null
                              ? null
                              : () => onViewMap!(report),
                        ),
                      ),
                    ),
                    child: const Text(
                      'Lihat Status Laporan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: blue,
                      side: const BorderSide(color: blue),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () =>
                        Navigator.popUntil(context, (r) => r.isFirst),
                    child: const Text(
                      'Kembali ke Beranda',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({super.key, required this.report, this.onViewMap});
  final ReportData report;
  final VoidCallback? onViewMap;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  late ReportData report;
  bool isLoading = false;
  String? loadError;

  @override
  void initState() {
    super.initState();
    report = widget.report;
    if (report.isOnlineReport) {
      isLoading = true;
      _loadServerDetail();
    }
  }

  Future<void> _loadServerDetail() async {
    try {
      final serverReport = await ambilDetailLaporanDariApi(widget.report.id);
      if (!mounted) return;
      setState(() {
        report = serverReport;
        loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => loadError =
            'Detail server gagal dimuat. Data laporan yang tersimpan tetap ditampilkan. $error',
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Laporan')),
    body: Column(
      children: [
        if (isLoading) const LinearProgressIndicator(minHeight: 2),
        if (loadError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              loadError!,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: line),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A17324D),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _ReportPhotoGallery(report: report, compact: true),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (report.number.trim().isNotEmpty)
                                      Text(
                                        report.number.trim(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: navy,
                                        ),
                                      ),
                                    if (report.title.trim().isNotEmpty)
                                      Text(
                                        report.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: muted,
                                        ),
                                      ),
                                    Text(
                                      report.kind,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: navy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              _ReportStatusBadge(status: report.status),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 15,
                                color: muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  report.location,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (report.address.trim().isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              'Alamat: ${report.address}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (report.latitude != null &&
                              report.longitude != null) ...[
                            const SizedBox(height: 5),
                            Text(
                              'Koordinat: ${report.latitude}, ${report.longitude}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (report.eventDate.isNotEmpty ||
                              report.eventTime.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 13,
                                  color: muted,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    '${report.eventDate}  ${report.eventTime}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (report.number.trim().isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(
                                  Icons.description_outlined,
                                  size: 14,
                                  color: muted,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    'Nomor laporan ${report.number.trim()}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (report.condition.isNotEmpty ||
                  report.victims > 0 ||
                  report.needs.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: paleBlue.withValues(alpha: .65),
                    border: Border.all(color: line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      _detailMetric(
                        Icons.people_alt_rounded,
                        report.victims > 0 ? '${report.victims}' : 'â€”',
                        'Korban terdampak',
                      ),
                      const SizedBox(
                        height: 58,
                        child: VerticalDivider(width: 1),
                      ),
                      _detailMetric(
                        Icons.restaurant_rounded,
                        report.needs.isEmpty ? 'â€”' : report.needs.join(', '),
                        'Kebutuhan bantuan',
                      ),
                      const SizedBox(
                        height: 58,
                        child: VerticalDivider(width: 1),
                      ),
                      _detailMetric(
                        Icons.health_and_safety_rounded,
                        report.condition.isEmpty ? 'â€”' : report.condition,
                        'Kondisi',
                      ),
                    ],
                  ),
                ),
              ],
              if (report.description.trim().isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Keterangan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: line),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    report.description,
                    style: const TextStyle(color: muted, height: 1.45),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                'Timeline Laporan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),
              const SizedBox(height: 12),
              _Timeline(report: report),
              if (report.createdAt.isNotEmpty ||
                  report.verifiedAt.isNotEmpty ||
                  report.followedUpAt.isNotEmpty ||
                  report.completedAt.isNotEmpty) ...[
                const Divider(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.schedule_rounded, size: 19, color: muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Terakhir diperbarui',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _lastReportUpdate(report),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: report.latitude != null && report.longitude != null
                      ? widget.onViewMap
                      : null,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(
                    report.latitude != null && report.longitude != null
                        ? 'Lihat di Peta'
                        : 'Koordinat belum tersedia',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _detailMetric(IconData icon, String value, String label) => Expanded(
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 7),
    child: Column(
      children: [
        Icon(icon, color: blue, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: navy,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 2,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 10.5),
        ),
      ],
    ),
  ),
);

class _ReportPhotoGallery extends StatefulWidget {
  const _ReportPhotoGallery({required this.report, this.compact = false});
  final ReportData report;
  final bool compact;
  @override
  State<_ReportPhotoGallery> createState() => _ReportPhotoGalleryState();
}

class _ReportPhotoGalleryState extends State<_ReportPhotoGallery> {
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final count = report.photos.length > report.photoPaths.length
        ? report.photos.length
        : report.photoPaths.length;
    return SizedBox(
      width: widget.compact ? 112 : double.infinity,
      height: widget.compact ? 150 : 210,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: count == 0
            ? _photoPlaceholder()
            : Stack(
                children: [
                  PageView.builder(
                    itemCount: count,
                    onPageChanged: (value) => setState(() => page = value),
                    itemBuilder: (context, index) {
                      final image = index < report.photos.length
                          ? Image.memory(
                              report.photos[index],
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _photoPlaceholder(),
                            )
                          : Image(
                              image: _reportImageProvider(
                                report.photoPaths[index],
                              ),
                              fit: BoxFit.cover,
                              errorBuilder: (_, error, _) => _reportPhotoError(
                                report.photoPaths[index],
                                error,
                                _photoPlaceholder(),
                              ),
                            );
                      return SizedBox.expand(child: image);
                    },
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .58),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        '${page + 1}/$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
    color: paleBlue,
    alignment: Alignment.center,
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, color: blue, size: 34),
        SizedBox(height: 6),
        Text(
          'Foto belum tersedia',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 12),
        ),
      ],
    ),
  );
}

class _ReportStatusBadge extends StatelessWidget {
  const _ReportStatusBadge({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _statusBackground(status),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        _displayReportStatus(status),
        style: TextStyle(
          color: _statusForeground(status),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _displayReportStatus(String status) {
  switch (status.trim().toLowerCase()) {
    case 'menunggu':
      return 'Menunggu';
    case 'diproses':
      return 'Diproses';
    case 'diterima':
      return 'Diterima';
    case 'ditolak':
      return 'Ditolak';
    case 'belum terkirim':
      return 'Belum terkirim';
    default:
      return status.isEmpty ? 'Status belum tersedia' : status;
  }
}

Color _statusForeground(String status) {
  switch (status.trim().toLowerCase()) {
    case 'diproses':
      return Colors.deepOrange;
    case 'diterima':
      return const Color(0xFF187243);
    case 'ditolak':
      return const Color(0xFFB4232E);
    default:
      return navy;
  }
}

Color _statusBackground(String status) {
  switch (status.trim().toLowerCase()) {
    case 'diproses':
      return const Color(0xFFFFF1E8);
    case 'diterima':
      return const Color(0xFFE6F5EB);
    case 'ditolak':
      return const Color(0xFFFDEBEC);
    default:
      return paleBlue;
  }
}

Color _statusTimelineColor(String status) {
  switch (status.trim().toLowerCase()) {
    case 'diproses':
      return Colors.orange;
    case 'diterima':
      return Colors.green;
    case 'ditolak':
      return const Color(0xFFB4232E);
    case 'menunggu':
      return navy;
    default:
      return line;
  }
}

IconData _statusTimelineIcon(String status) {
  switch (status.trim().toLowerCase()) {
    case 'menunggu':
      return Icons.hourglass_empty_rounded;
    case 'diproses':
      return Icons.sync_rounded;
    case 'diterima':
      return Icons.check_circle_outline_rounded;
    case 'ditolak':
      return Icons.cancel_outlined;
    default:
      return Icons.info_outline_rounded;
  }
}

String _formatReportDate(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final day = date.day.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day ${months[date.month - 1]} ${date.year}, $hour:$minute';
}

String _lastReportUpdate(ReportData report) {
  for (final event in report.statusHistory.reversed) {
    final formatted = _formatReportDate(event.changedAt);
    if (formatted.isNotEmpty) return formatted;
  }
  for (final value in [
    report.completedAt,
    report.followedUpAt,
    report.verifiedAt,
    report.createdAt,
  ]) {
    final formatted = _formatReportDate(value);
    if (formatted.isNotEmpty) return formatted;
  }
  return '';
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.report});
  final ReportData report;

  @override
  Widget build(BuildContext context) {
    final events = List<ReportStatusEvent>.of(report.statusHistory)
      ..sort((left, right) {
        final leftDate = DateTime.tryParse(left.changedAt);
        final rightDate = DateTime.tryParse(right.changedAt);
        if (leftDate == null && rightDate == null) return 0;
        if (leftDate == null) return -1;
        if (rightDate == null) return 1;
        return leftDate.compareTo(rightDate);
      });
    final rows = <_TimeRow>[
      _TimeRow(
        color: report.isOnlineReport ? blue : line,
        icon: report.isOnlineReport ? Icons.send_rounded : Icons.save_outlined,
        title: report.isOnlineReport
            ? 'Laporan Dikirim'
            : 'Laporan Disimpan di Perangkat',
        subtitle: _formatReportDate(report.createdAt),
        isLast: false,
      ),
    ];

    for (final event in events) {
      final date = _formatReportDate(event.changedAt);
      final subtitle = [
        if (event.previousStatus.trim().isNotEmpty)
          'Sebelumnya: ${_displayReportStatus(event.previousStatus)}',
        if (date.isNotEmpty) date,
        if (event.note.trim().isNotEmpty) event.note.trim(),
      ].join(' Â· ');
      rows.add(
        _TimeRow(
          color: _statusTimelineColor(event.newStatus),
          icon: _statusTimelineIcon(event.newStatus),
          title: _displayReportStatus(event.newStatus),
          subtitle: subtitle,
          isLast: false,
        ),
      );
    }

    final lastEventStatus = events.isEmpty ? '' : events.last.newStatus;
    if (events.isEmpty ||
        lastEventStatus.toLowerCase() != report.status.trim().toLowerCase()) {
      final isInitialWaiting =
          report.isOnlineReport &&
          report.status.trim().toLowerCase() == 'menunggu';
      rows.add(
        _TimeRow(
          color: _statusTimelineColor(report.status),
          icon: _statusTimelineIcon(report.status),
          title: _displayReportStatus(report.status),
          subtitle: isInitialWaiting ? _formatReportDate(report.createdAt) : '',
          isLast: true,
        ),
      );
    } else if (rows.isNotEmpty) {
      final last = rows.removeLast();
      rows.add(
        _TimeRow(
          color: last.color,
          icon: last.icon,
          title: last.title,
          subtitle: last.subtitle,
          isLast: true,
        ),
      );
    }

    return Column(children: rows);
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isLast,
  });
  final Color color;
  final IconData icon;
  final String title, subtitle;
  final bool isLast;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 50,
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 21),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: const Color(0xFFDCE5EF)),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: color.withValues(alpha: color == line ? .07 : .09),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: color.withValues(alpha: color == line ? .12 : .14),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle.isEmpty ? 'â€”' : subtitle,
                    style: const TextStyle(color: muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ReportStorage {
  static Future<io.Directory> _root() async {
    final documents = await getApplicationDocumentsDirectory();
    final root = io.Directory(
      '${documents.path}${io.Platform.pathSeparator}lapor_bencana_reports',
    );
    await root.create(recursive: true);
    return root;
  }

  static Future<List<ReportData>> load() async {
    try {
      return await _read();
    } catch (_) {
      return [];
    }
  }

  static Future<void> removeById(String reportId) async {
    final root = await _root();
    final reports = await _read();
    final count = reports.length;
    reports.removeWhere((report) => report.id == reportId);
    if (reports.length != count) await _writeIndex(root, reports);
  }

  static Future<List<ReportData>> _read() async {
    final root = await _root();
    final index = io.File(
      '${root.path}${io.Platform.pathSeparator}reports.json',
    );
    final backup = io.File('${index.path}.bak');
    Object? readError;
    for (final source in [index, backup]) {
      if (!await source.exists()) continue;
      try {
        final decoded = jsonDecode(await source.readAsString());
        if (decoded is! List) {
          throw const FormatException('Invalid report index');
        }
        final reports = decoded
            .whereType<Map<String, dynamic>>()
            .map(ReportData.fromJson)
            .toList();
        return reports.map((report) {
          final safeId = report.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
          final reportPhotoPrefix = io.Directory(
            '${root.path}${io.Platform.pathSeparator}$safeId${io.Platform.pathSeparator}',
          ).absolute.path.toLowerCase();
          return report.withPhotoPaths(
            report.photoPaths
                .where(
                  (path) =>
                      io.File(path).absolute.path
                          .toLowerCase()
                          .startsWith(reportPhotoPrefix),
                )
                .toList(),
          );
        }).toList();
      } catch (error) {
        readError = error;
      }
    }
    if (readError != null) throw readError;
    return [];
  }

  static Future<ReportData> save(ReportData report) async {
    final root = await _root();
    final safeId = report.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final photoDirectory = io.Directory(
      '${root.path}${io.Platform.pathSeparator}$safeId',
    );
    await photoDirectory.create(recursive: true);
    final savedPaths = <String>[];
    for (var i = 0; i < report.photos.length; i++) {
      final bytes = report.photos[i];
      final isPng =
          bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47 &&
          bytes[4] == 0x0D &&
          bytes[5] == 0x0A &&
          bytes[6] == 0x1A &&
          bytes[7] == 0x0A;
      final extension = isPng ? 'png' : 'jpg';
      final file = io.File(
        '${photoDirectory.path}${io.Platform.pathSeparator}photo_${i + 1}.$extension',
      );
      await file.writeAsBytes(bytes, flush: true);
      savedPaths.add(file.path);
    }
    final savedReport = report.withPhotoPaths(savedPaths);
    final reports = await _read();
    reports.removeWhere((existing) => existing.id == savedReport.id);
    reports.insert(0, savedReport);
    await _writeIndex(root, reports);
    return savedReport;
  }

  static Future<void> _writeIndex(
    io.Directory root,
    List<ReportData> reports,
  ) async {
    final separator = io.Platform.pathSeparator;
    final index = io.File('${root.path}${separator}reports.json');
    final backup = io.File('${index.path}.bak');
    final temporary = io.File(
      '${index.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await temporary.writeAsString(
      jsonEncode(reports.map((report) => report.toJson()).toList()),
      flush: true,
    );
    if (await backup.exists()) await backup.delete();
    if (await index.exists()) await index.rename(backup.path);
    try {
      await temporary.rename(index.path);
    } catch (_) {
      if (!await index.exists() && await backup.exists()) {
        await backup.rename(index.path);
      }
      rethrow;
    }
  }
}
