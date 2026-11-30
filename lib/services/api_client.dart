import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/skill.dart';

/// Dilempar ketika request API mengembalikan status selain 2xx.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;

  /// Body respons mentah dari server.
  final String message;

  /// Pesan yang aman ditampilkan ke pengguna.
  ///
  /// Body mentah tidak ditampilkan karena bisa berisi halaman error HTML
  /// Django. Untuk 400, pesan validasi pertama dari DRF ikut ditampilkan.
  String get userMessage {
    switch (statusCode) {
      case 400:
        final detail = _firstValidationMessage();
        return detail == null
            ? 'Data tidak valid.'
            : 'Data tidak valid: $detail';
      case 401:
        return 'Sesi berakhir, silakan login kembali.';
      case 403:
        return 'Akun ini tidak punya izin untuk aksi tersebut.';
      case 404:
        return 'Data tidak ditemukan.';
      default:
        return statusCode >= 500
            ? 'Server sedang bermasalah (status $statusCode).'
            : 'Permintaan gagal (status $statusCode).';
    }
  }

  /// Mengambil pesan pertama dari body error DRF, misalnya
  /// `{"name": ["Ensure this field has no more than 100 characters."]}`.
  String? _firstValidationMessage() {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map && decoded.isNotEmpty) {
        final value = decoded.values.first;
        if (value is List && value.isNotEmpty) return value.first.toString();
        if (value is String) return value;
      }
    } on FormatException {
      // Body bukan JSON (mis. HTML), pakai pesan umum.
    }
    return null;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Klien HTTP untuk backend Django REST Framework MyPortfolio.
///
/// Header ditulis sebagai string biasa (bukan `HttpHeaders` dari `dart:io`)
/// agar tetap bisa di-build untuk Flutter Web.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static const Map<String, String> _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=UTF-8',
  };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> _authHeaders(String token) => {
    ..._jsonHeaders,
    'Authorization': 'Token $token',
  };

  /// Decode body sebagai UTF-8 agar karakter non-ASCII tidak rusak.
  dynamic _decode(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    final response = await _client.get(
      _uri(path),
      headers: const {'Accept': 'application/json'},
    );
    _ensureSuccess(response);
    return (_decode(response) as List<dynamic>)
        .map((item) => fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<T> _post<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> json) fromJson, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri(path),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _ensureSuccess(response);
    return fromJson(_decode(response) as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Experiences
  // ---------------------------------------------------------------------------

  Future<List<Experience>> getExperiences() =>
      _getList('/api/v1/experiences/', Experience.fromJson);

  Future<Experience> createExperience(
    Experience experience, {
    required String token,
  }) => _post(
    '/api/v1/experiences/',
    experience.toJson(),
    Experience.fromJson,
    token: token,
  );

  // ---------------------------------------------------------------------------
  // Skills (Tugas 6)
  // ---------------------------------------------------------------------------

  /// `GET /api/v1/skills/` (publik).
  Future<List<Skill>> getSkills() =>
      _getList('/api/v1/skills/', Skill.fromJson);

  /// `POST /api/v1/skills/` (butuh token superuser).
  Future<Skill> createSkill(Skill skill, {required String token}) =>
      _post('/api/v1/skills/', skill.toJson(), Skill.fromJson, token: token);

  /// `DELETE /api/v1/skills/<id>/` (butuh token superuser).
  Future<void> deleteSkill(int id, {required String token}) async {
    final response = await _client.delete(
      _uri('/api/v1/skills/$id/'),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);
  }

  // ---------------------------------------------------------------------------
  // Auth
  // ---------------------------------------------------------------------------

  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: _jsonHeaders,
      body: jsonEncode({'username': username, 'password': password}),
    );
    _ensureSuccess(response);
    return (_decode(response) as Map<String, dynamic>)['token'] as String;
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, utf8.decode(response.bodyBytes));
  }
}
