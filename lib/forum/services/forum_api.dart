import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nebengkui_mobile/config.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';
import 'package:nebengkui_mobile/services/api_client.dart';

/// Mengubah error API menjadi pesan yang ramah pengguna.
///
/// Mengurai balasan error DRF, mis. `{"max_quota": ["Kuota harus ..."]}`.
String forumErrorMessage(Object error) {
  if (error is ApiException) {
    try {
      final decoded = jsonDecode(error.message);
      if (decoded is Map<String, dynamic>) {
        final parts = <String>[];
        decoded.forEach((key, value) {
          final text = value is List ? value.join(' ') : value.toString();
          parts.add(
            key == 'detail' || key == 'non_field_errors' ? text : '$key: $text',
          );
        });
        if (parts.isNotEmpty) return parts.join(' | ');
      }
    } on FormatException {
      // Bukan JSON (mis. halaman error HTML); pakai pesan standar di bawah.
    }
    switch (error.statusCode) {
      case 401:
        return 'Sesi tidak valid. Silakan login kembali.';
      case 403:
        return 'Kamu tidak punya izin untuk tindakan ini.';
      case 404:
        return 'Post tidak ditemukan.';
      default:
        return error.statusCode >= 500
            ? 'Terjadi kesalahan pada server.'
            : 'Permintaan gagal (${error.statusCode}).';
    }
  }
  return 'Tidak dapat terhubung ke server.';
}

/// Klien API modul Forum Tebengan.
///
/// Dipisah dari `ApiClient` bersama agar tidak bentrok saat merge antar anggota.
class ForumApi {
  ForumApi({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static const String _postsPath = '/api/forum/posts/';

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  /// Token opsional pada GET: jika ada, server mengisi `is_mine` dan
  /// `my_reservation_status`.
  Map<String, String> _headers({String? token, bool jsonBody = false}) => {
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Token $token',
    if (jsonBody) 'Content-Type': 'application/json; charset=UTF-8',
  };

  /// `GET /api/forum/posts/` (publik). `mine: true` butuh token.
  Future<List<RidePost>> getPosts({String? token, bool mine = false}) async {
    final response = await _client.get(
      _uri(_postsPath, mine ? const {'mine': '1'} : null),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return decoded
        .map((item) => RidePost.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// `POST /api/forum/posts/` (wajib token).
  Future<RidePost> createPost(
    RidePostInput input, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri(_postsPath),
      headers: _headers(token: token, jsonBody: true),
      body: jsonEncode(input.toJson()),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return RidePost.fromJson(decoded);
  }

  /// `DELETE /api/forum/posts/<id>/` (hanya pembuat post).
  Future<void> deletePost(int id, {required String token}) async {
    final response = await _client.delete(
      _uri('$_postsPath$id/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw ApiException(response.statusCode, utf8.decode(response.bodyBytes));
  }
}
