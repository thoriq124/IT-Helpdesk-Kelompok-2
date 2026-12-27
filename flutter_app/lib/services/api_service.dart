import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client _client;
  String? _token;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  String? get token => _token;

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> _headers({bool json = true}) {
    final map = <String, String>{
      'Accept': 'application/json',
    };
    if (json) {
      map['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (_token != null && _token!.isNotEmpty) {
      map['Authorization'] = 'Bearer $_token';
    }
    return map;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) async {
    return _send(() => _client
        .get(ApiConfig.endpoint(path, query), headers: _headers())
        .timeout(const Duration(seconds: 15)));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(() => _client
        .post(
          ApiConfig.endpoint(path),
          headers: _headers(),
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(const Duration(seconds: 15)));
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _send(() => _client
        .put(
          ApiConfig.endpoint(path),
          headers: _headers(),
          body: jsonEncode(body ?? <String, dynamic>{}),
        )
        .timeout(const Duration(seconds: 15)));
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _send(() => _client
        .delete(ApiConfig.endpoint(path), headers: _headers())
        .timeout(const Duration(seconds: 15)));
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    File? photoFile,
    String photoField = 'photo',
  }) async {
    try {
      final request = http.MultipartRequest('POST', ApiConfig.endpoint(path));
      request.headers.addAll(_headers(json: false));
      request.fields.addAll(fields);
      if (photoFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath(photoField, photoFile.path),
        );
      }
      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      return _parseResponse(response);
    } on SocketException {
      throw const ApiException(
        'Server tidak dapat dijangkau. Periksa koneksi internet dan layanan Helpdesk.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Koneksi ke server melebihi batas waktu. Periksa koneksi internet dan layanan Helpdesk.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Gagal mengirim data ke server: $e');
    }
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() fn) async {
    try {
      final res = await fn();
      return _parseResponse(res);
    } on SocketException {
      throw const ApiException(
        'Server tidak dapat dijangkau. Periksa koneksi internet dan layanan Helpdesk.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Waktu koneksi habis. Periksa koneksi internet dan layanan Helpdesk.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Terjadi kesalahan jaringan: $e');
    }
  }

  Map<String, dynamic> _parseResponse(http.Response res) {
    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(res.body);
      decoded = raw is Map<String, dynamic>
          ? raw
          : {'success': false, 'message': 'Respons server tidak valid.'};
    } catch (_) {
      throw ApiException(
        'Respons server tidak valid (HTTP ${res.statusCode}). Periksa koneksi internet dan layanan Helpdesk.',
        res.statusCode,
      );
    }

    if (res.statusCode >= 200 && res.statusCode < 300 && decoded['success'] == true) {
      return decoded;
    }

    final msg = (decoded['message'] as String?) ??
        'Permintaan gagal diproses (HTTP ${res.statusCode}).';
    throw ApiException(msg, res.statusCode);
  }
}
