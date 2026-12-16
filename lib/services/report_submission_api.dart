import 'api_client.dart';

class ReportApiSubmission {
  const ReportApiSubmission({
    required this.reportId,
    required this.reportNumber,
    this.status,
    this.submittedAt,
  });

  final String reportId;
  final String reportNumber;
  final String? status;
  final DateTime? submittedAt;
}

/// Shared submission path for ordinary and SOS reports.
Future<ReportApiSubmission> submitReportFields({
  required ApiClient client,
  required String token,
  required Map<String, String> fields,
  List<MultipartUploadFile> files = const [],
}) => _submitReportFields(
  client: client,
  token: token,
  fields: fields,
  files: files,
  path: '/reports',
);

/// SOS uses a separate authenticated route so the backend can assign its
/// trusted SOS marker and critical priority without trusting client fields.
Future<ReportApiSubmission> submitSosReportFields({
  required ApiClient client,
  required String token,
  required Map<String, String> fields,
  List<MultipartUploadFile> files = const [],
}) => _submitReportFields(
  client: client,
  token: token,
  fields: fields,
  files: files,
  path: '/reports/sos',
);

Future<ReportApiSubmission> _submitReportFields({
  required ApiClient client,
  required String token,
  required Map<String, String> fields,
  required List<MultipartUploadFile> files,
  required String path,
}) async {
  final response = await client.postMultipart(
    path,
    token: token,
    fields: fields,
    files: files,
  );
  final decoded = ApiClient.decodeObject(response);
  if (response.statusCode != 201) {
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
    throw ApiException(
      validationMessage ??
          ApiClient.messageFrom(decoded, 'Laporan gagal dikirim.'),
      statusCode: response.statusCode,
      body: decoded,
    );
  }
  final data = decoded['data'];
  final report = data is Map ? data['report'] : null;
  if (report is! Map) {
    throw const ApiException('Respons laporan dari server tidak valid.');
  }
  final map = Map<String, dynamic>.from(report);
  final id = map['id'];
  final number = map['report_number'];
  if (id == null || number is! String || number.trim().isEmpty) {
    throw const ApiException('Server tidak mengembalikan identitas laporan.');
  }
  return ReportApiSubmission(
    reportId: '$id',
    reportNumber: number,
    status: map['status'] as String?,
    submittedAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
  );
}
