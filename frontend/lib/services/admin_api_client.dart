import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config/admin_api_config.dart';

class AdminApiException implements Exception {
  const AdminApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AdminApiClient {
  AdminApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) => _send('POST', path, body: body, token: token);

  Future<Map<String, dynamic>> get(String path, {String? token}) =>
      _send('GET', path, token: token);

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) => _send('PUT', path, body: body, token: token);

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) => _send('PATCH', path, body: body, token: token);

  Future<Map<String, dynamic>> delete(String path, {String? token}) =>
      _send('DELETE', path, token: token);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('${AdminApiConfig.baseUrl}$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (token != null) headers['Authorization'] = 'Bearer $token';

    try {
      _debugLog('Request $method $uri');
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);
      _debugLog('Response $method $uri -> HTTP ${response.statusCode}');
      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const AdminApiException('Format respons server tidak dikenali.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AdminApiException(
          _errorMessage(decoded, response.statusCode),
          statusCode: response.statusCode,
        );
      }
      return decoded;
    } on AdminApiException {
      rethrow;
    } on TimeoutException catch (error) {
      _debugLog('Timeout $method $uri (${error.runtimeType})');
      throw const AdminApiException(
        'Request ke server melewati batas waktu. Periksa koneksi dan coba lagi.',
      );
    } on http.ClientException catch (error) {
      _debugLog('Client/network error $method $uri: ${error.message}');
      final detail = error.message.trim();
      throw AdminApiException(
        detail.isEmpty
            ? 'Browser gagal menyelesaikan request. Periksa koneksi API dan izin CORS untuk origin Admin.'
            : 'Browser gagal menyelesaikan request. Periksa koneksi API dan izin CORS untuk origin Admin. ($detail)',
      );
    } on FormatException catch (error) {
      _debugLog('Invalid JSON response $method $uri: ${error.message}');
      throw const AdminApiException('Respons server bukan JSON yang valid.');
    } on Exception catch (error) {
      final errorType = error.runtimeType.toString();
      _debugLog('Unexpected error $method $uri ($errorType): $error');
      if (errorType == 'SocketException') {
        throw const AdminApiException(
          'Koneksi socket ke API gagal. Periksa apakah Laravel berjalan dan alamat API dapat dijangkau.',
        );
      }
      rethrow;
    }
  }

  String _errorMessage(Map<String, dynamic> json, int statusCode) {
    final errors = json['errors'];
    if (errors is Map<String, dynamic>) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    final message = json['message'];
    if (message is String && message.isNotEmpty) return message;
    if (statusCode == 401) return 'Email atau password salah.';
    if (statusCode == 403) return 'Akses ditolak.';
    return 'Permintaan gagal (HTTP $statusCode). Silakan coba lagi.';
  }

  void _debugLog(String message) {
    if (kDebugMode) debugPrint('[Admin API] $message');
  }
}
