import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/config.dart';
import 'package:nebengkui_mobile/maps/models/catatan_penjemputan.dart';
import 'package:nebengkui_mobile/maps/models/titik_kumpul.dart';

/// Error dari web service (atau dari koneksi) yang bisa ditampilkan ke UI.
class MapsApiException implements Exception {
  const MapsApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'MapsApiException($statusCode): $message';
}

/// Client HTTP untuk modul Peta & Titik Kumpul.
///
/// Sesi login, base URL, dan HTTP client diambil dari [AuthService], sama
/// seperti modul Profil, sehingga semua modul memakai satu sesi yang sama.
class MapsApiClient {
  MapsApiClient({AuthService? auth, http.Client? client})
    : _auth = auth ?? AuthService.instance,
      _client = client ?? (auth ?? AuthService.instance).client;

  static final MapsApiClient instance = MapsApiClient();

  final AuthService _auth;
  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 25);

  // ------------------------------------------------------------------ titik

  /// `GET /api/v1/maps/titik/`. Publik; bila sudah login, `isStarred`
  /// mengikuti akun. Dengan [lat] dan [lon], server mengurutkan dari terdekat.
  Future<List<TitikKumpul>> fetchTitik({
    double? lat,
    double? lon,
    String? query,
  }) async {
    final params = <String, String>{
      if (lat != null && lon != null) ...{'lat': '$lat', 'lon': '$lon'},
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final uri = _auth
        .uri(titikPath)
        .replace(queryParameters: params.isEmpty ? null : params);

    final response = await _request(
      () => _client.get(uri, headers: _auth.headers()),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const MapsApiException(
        500,
        'Format daftar titik dari server tidak valid.',
      );
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TitikKumpul.fromJson)
        .toList();
  }

  /// `POST /api/v1/maps/titik/<id>/star/`. Toggle: memberi atau membatalkan
  /// star. Wajib login.
  Future<TitikKumpul> toggleStar(int titikId) async {
    final response = await _request(
      () => _client.post(
        _auth.uri('$titikPath$titikId/star/'),
        headers: _auth.headers(json: true),
      ),
    );
    _ensureSuccess(response);
    return TitikKumpul.fromJson(_decodeMap(response.body));
  }

  // ---------------------------------------------------------------- catatan

  Future<List<CatatanPenjemputan>> fetchCatatan() async {
    final response = await _request(
      () => _client.get(_auth.uri(catatanPath), headers: _auth.headers()),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const MapsApiException(
        500,
        'Format daftar catatan dari server tidak valid.',
      );
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(CatatanPenjemputan.fromJson)
        .toList();
  }

  Future<CatatanPenjemputan> createCatatan(String teks, {int? titikId}) async {
    final response = await _request(
      () => _client.post(
        _auth.uri(catatanPath),
        headers: _auth.headers(json: true),
        body: jsonEncode(<String, dynamic>{'teks': teks, 'titik': titikId}),
      ),
    );
    _ensureSuccess(response);
    return CatatanPenjemputan.fromJson(_decodeMap(response.body));
  }

  Future<CatatanPenjemputan> updateCatatan(int id, String teks) async {
    final response = await _request(
      () => _client.patch(
        _auth.uri('$catatanPath$id/'),
        headers: _auth.headers(json: true),
        body: jsonEncode(<String, dynamic>{'teks': teks}),
      ),
    );
    _ensureSuccess(response);
    return CatatanPenjemputan.fromJson(_decodeMap(response.body));
  }

  Future<void> deleteCatatan(int id) async {
    final response = await _request(
      () => _client.delete(_auth.uri('$catatanPath$id/'), headers: _auth.headers()),
    );
    _ensureSuccess(response); // 204 No Content: tidak ada body untuk didecode
  }

  // ---------------------------------------------------------------- helper

  Future<http.Response> _request(Future<http.Response> Function() send) async {
    try {
      return await send().timeout(_timeout);
    } on TimeoutException {
      throw const MapsApiException(
        0,
        'Server terlalu lama merespons. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const MapsApiException(
        0,
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    } catch (error) {
      throw MapsApiException(0, 'Tidak dapat terhubung ke server. ($error)');
    }
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    // Sesi sudah tidak berlaku di server: samakan status login di aplikasi.
    if (response.statusCode == 401 || response.statusCode == 403) {
      _auth.clearSession();
    }

    final message = _messageFromBody(response.body);
    throw MapsApiException(
      response.statusCode,
      message.isEmpty
          ? 'Terjadi kesalahan (status ${response.statusCode}).'
          : message,
    );
  }

  Map<String, dynamic> _decodeMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const MapsApiException(500, 'Format response server tidak valid.');
  }

  /// Membaca pesan error DRF: `{"detail": "..."}` atau `{"teks": ["..."]}`.
  /// Body mentah (misalnya halaman HTML error) sengaja tidak ditampilkan.
  String _messageFromBody(String body) {
    if (body.trim().isEmpty) return '';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return _messageFromMap(decoded);
      if (decoded is List && decoded.isNotEmpty) return decoded.first.toString();
    } catch (_) {
      // Bukan JSON.
    }
    return '';
  }

  String _messageFromMap(Map<dynamic, dynamic> map) {
    for (final key in const ['detail', 'message', 'error']) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    for (final value in map.values) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is List && value.isNotEmpty) {
        final first = value.first;
        if (first is String && first.trim().isNotEmpty) return first.trim();
      }
    }
    return '';
  }
}