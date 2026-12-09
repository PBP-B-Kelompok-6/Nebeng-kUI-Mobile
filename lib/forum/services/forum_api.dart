import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/config.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Mengubah error API menjadi pesan yang ramah pengguna.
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
      // Bukan JSON; pakai pesan standar di bawah.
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
class ForumApi {
  ForumApi({
    http.Client? client,
    this.baseUrl = apiBaseUrl,
    AuthService? auth,
  })  : _auth = auth ?? AuthService.instance,
        _client = client ?? (auth ?? AuthService.instance).client;

  final AuthService _auth;
  final http.Client _client;
  final String baseUrl;

  static const String _postsPath = '/api/forum/posts/';

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  /// `GET /api/forum/posts/` (publik). `mine: true` butuh login.
  Future<List<RidePost>> getPosts({bool mine = false}) async {
    final response = await _client.get(
      _uri(_postsPath, mine ? const {'mine': '1'} : null),
      headers: _auth.headers(),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return decoded
        .map((item) => RidePost.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// `POST /api/forum/posts/` (wajib login).
  Future<RidePost> createPost(RidePostInput input) async {
    final response = await _client.post(
      _uri(_postsPath),
      headers: _auth.headers(json: true),
      body: jsonEncode(input.toJson()),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return RidePost.fromJson(decoded);
  }

  /// `DELETE /api/forum/posts/<id>/` (hanya pembuat post).
  Future<void> deletePost(int id) async {
    final response = await _client.delete(
      _uri('$_postsPath$id/'),
      headers: _auth.headers(),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    if (response.statusCode == 401) {
      _auth.clearSession();
    }
    throw ApiException(response.statusCode, utf8.decode(response.bodyBytes));
  }
}
