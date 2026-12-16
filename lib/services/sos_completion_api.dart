import 'api_client.dart';
import '../models/disaster_category.dart';

class SosCategoryOption {
  const SosCategoryOption(this.label, this.tokens);
  final String label;
  final List<String> tokens;
}

const sosCategoryOptions = <SosCategoryOption>[
  SosCategoryOption('Banjir', ['banjir']),
  SosCategoryOption('Gempa bumi', ['gempa']),
  SosCategoryOption('Tanah longsor', ['longsor']),
  SosCategoryOption('Kebakaran', ['kebakaran']),
  SosCategoryOption('Angin puting beliung', ['putingbeliung']),
  SosCategoryOption('Lainnya', ['bencanalainnya', 'lainnya']),
];

String normalizeSosCategory(String value) =>
    value.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');

DisasterCategory? resolveSosCategory(
  Iterable<DisasterCategory> categories,
  SosCategoryOption option,
) {
  for (final category in categories) {
    if (!category.isActive || category.id <= 0) continue;
    final normalized = normalizeSosCategory(
      '${category.name} ${category.slug}',
    );
    if (option.tokens.any(normalized.contains)) return category;
  }
  return null;
}

Map<String, String> buildSosCompletionFields({
  required int categoryId,
  required String condition,
  required bool hasVictims,
  required int victimCount,
  required List<String> needs,
  String? additionalNotes,
}) {
  final fields = <String, String>{
    'category_id': '$categoryId',
    'victim_condition': condition,
    'has_victims': hasVictims ? '1' : '0',
    'victim_count': hasVictims ? '$victimCount' : '0',
  };
  for (var index = 0; index < needs.length; index++) {
    fields['needs[$index]'] = needs[index];
  }
  if (additionalNotes != null && additionalNotes.trim().isNotEmpty) {
    fields['additional_notes'] = additionalNotes.trim();
  }
  return fields;
}

Future<Map<String, dynamic>> completeSosReport({
  required ApiClient client,
  required String token,
  required String reportId,
  required Map<String, String> fields,
  List<MultipartUploadFile> photos = const [],
}) async {
  final response = await client.postMultipart(
    '/reports/$reportId/sos-details',
    token: token,
    fields: fields,
    files: photos,
  );
  final decoded = ApiClient.decodeObject(response);
  if (response.statusCode != 200) {
    final errors = decoded['errors'];
    String? validationMessage;
    if (errors is Map) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty && value.first is String) {
          validationMessage = value.first as String;
          break;
        }
      }
    }
    final statusMessage = switch (response.statusCode) {
      401 => 'Sesi login berakhir. Silakan masuk kembali.',
      403 => 'Akun ini tidak memiliki akses untuk melengkapi SOS.',
      404 => 'Laporan SOS tidak ditemukan atau tidak dapat diakses.',
      422 => validationMessage ?? 'Periksa kembali informasi yang diisi.',
      _ => ApiClient.messageFrom(decoded, 'Informasi SOS gagal disimpan.'),
    };
    throw ApiException(
      statusMessage,
      statusCode: response.statusCode,
      body: decoded,
    );
  }

  final data = decoded['data'];
  final report = data is Map ? data['report'] : null;
  if (report is! Map || '${report['id']}' != reportId) {
    throw const ApiException(
      'Server tidak mengonfirmasi pembaruan pada laporan SOS yang sama.',
    );
  }
  return Map<String, dynamic>.from(report);
}
