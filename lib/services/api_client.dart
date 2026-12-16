import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../api_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.body});
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? body;
  @override
  String toString() => message;
}

class MultipartUploadFile {
  const MultipartUploadFile({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  final Uint8List bytes;
  final String filename;
  final String contentType;
}

class ApiClient {
  ApiClient({this.onUnauthorized});
  final Future<void> Function()? onUnauthorized;

  Future<http.Response> get(String path, {String? token}) => _send(
    () => http.get(_uri(path), headers: _headers(token)),
    token != null,
  );
  Future<http.Response> post(String path, {String? token, Object? body}) =>
      _send(
        () => http.post(
          _uri(path),
          headers: _headers(token, json: true),
          body: _body(body),
        ),
        token != null,
      );
  Future<http.Response> put(String path, {String? token, Object? body}) =>
      _send(
        () => http.put(
          _uri(path),
          headers: _headers(token, json: true),
          body: _body(body),
        ),
        token != null,
      );
  Future<http.Response> patch(String path, {String? token, Object? body}) =>
      _send(
        () => http.patch(
          _uri(path),
          headers: _headers(token, json: true),
          body: _body(body),
        ),
        token != null,
      );
  Future<http.Response> delete(String path, {String? token}) => _send(
    () => http.delete(_uri(path), headers: _headers(token)),
    token != null,
  );

  Future<http.Response> postMultipart(
    String path, {
    required String token,
    required Map<String, String> fields,
    List<MultipartUploadFile> files = const [],
  }) async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(_headers(token))
      ..fields.addAll(fields);
    for (final file in files) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'photos[]',
          file.bytes,
          filename: file.filename,
          contentType: http.MediaType.parse(file.contentType),
        ),
      );
    }
    try {
      final streamed = await request.send().timeout(
        const Duration(seconds: 15),
      );
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 401) await onUnauthorized?.call();
      return response;
    } on TimeoutException {
      throw const ApiException('Koneksi ke server terlalu lama.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server.');
    } catch (_) {
      throw const ApiException('Tidak dapat terhubung ke server.');
    }
  }

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');
  Map<String, String> _headers(String? token, {bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };
  String? _body(Object? body) => body == null ? null : jsonEncode(body);

  Future<http.Response> _send(
    Future<http.Response> Function() request,
    bool authenticated,
  ) async {
    late final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApiException('Koneksi ke server terlalu lama.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server.');
    } catch (_) {
      throw const ApiException('Tidak dapat terhubung ke server.');
    }
    if (response.statusCode == 401 && authenticated) {
      await onUnauthorized?.call();
    }
    return response;
  }

  static Map<String, dynamic> decodeObject(http.Response response) {
    try {
      final value = jsonDecode(response.body);
      if (value is Map<String, dynamic>) return value;
    } catch (_) {}
    throw const ApiException('Respons server tidak dapat diproses.');
  }

  static String messageFrom(Map<String, dynamic> body, String fallback) {
    final message = body['message'];
    return message is String && message.isNotEmpty ? message : fallback;
  }
}
