import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nebengkui_mobile/config.dart';
import 'package:nebengkui_mobile/reservasi/models/pesan_chat.dart';
import 'package:nebengkui_mobile/reservasi/models/reservasi.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  String get readableMessage {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map<String, dynamic>) {
        if (decoded['detail'] != null) return decoded['detail'].toString();
        if (decoded['message'] != null) return decoded['message'].toString();
        if (decoded['error'] != null) return decoded['error'].toString();
        if (decoded['non_field_errors'] is List &&
            (decoded['non_field_errors'] as List).isNotEmpty) {
          return (decoded['non_field_errors'] as List).first.toString();
        }
      }
    } catch (_) {
      // Abaikan jika respons bukan JSON
    }
    return message;
  }

  @override
  String toString() => 'ApiException($statusCode): $readableMessage';
}

class ApiClient {
  ApiClient({
    http.Client? client,
    this.baseUrl = apiBaseUrl,
    this.reservasiPrefix = reservasiApiPrefix,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final String reservasiPrefix;

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('$baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) return base;
    return base.replace(queryParameters: queryParameters);
  }

  Map<String, String> _authHeaders(String token, {bool jsonBody = false}) {
    return {
      'Accept': 'application/json',
      'Authorization': 'Token $token',
      if (jsonBody) 'Content-Type': 'application/json; charset=UTF-8',
    };
  }

  Future<String> login(String username, String password) async {
    final response = await _client.post(
      _uri(authLoginPath),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({'username': username, 'password': password}),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final dynamic nestedData = decoded['data'];
    final token =
        decoded['token'] ??
        decoded['key'] ??
        (nestedData is Map<String, dynamic> ? nestedData['token'] : null);

    if (token is String && token.isNotEmpty) {
      return token;
    }
    throw ApiException(
      response.statusCode,
      'Token tidak ditemukan pada respons login: ${response.body}',
    );
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri(authLogoutPath),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);
  }

  Future<List<Reservasi>> getReservasiList({
    required String token,
    bool includeAll = false,
  }) async {
    final response = await _client.get(
      _uri(
        '$reservasiPrefix/api/reservasi/',
        includeAll ? const {'all': 'true'} : null,
      ),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => Reservasi.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Reservasi> decideReservasi({
    required int reservasiId,
    required String action,
    required String token,
  }) async {
    final response = await _client.post(
      _uri('$reservasiPrefix/api/reservasi/$reservasiId/decide/'),
      headers: _authHeaders(token, jsonBody: true),
      body: jsonEncode({'action': action}),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Reservasi.fromJson(decoded);
  }

  Future<Reservasi> selesaikanReservasi({
    required int reservasiId,
    required String token,
  }) async {
    final response = await _client.post(
      _uri('$reservasiPrefix/api/reservasi/$reservasiId/selesaikan/'),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Reservasi.fromJson(decoded);
  }

  Future<List<PesanChat>> getChatMessages({
    required int reservasiId,
    required String token,
  }) async {
    final response = await _client.get(
      _uri('$reservasiPrefix/api/reservasi/$reservasiId/chat/'),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => PesanChat.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<PesanChat> sendChatMessage({
    required int reservasiId,
    required String teks,
    required String token,
  }) async {
    final response = await _client.post(
      _uri('$reservasiPrefix/api/reservasi/$reservasiId/chat/'),
      headers: _authHeaders(token, jsonBody: true),
      body: jsonEncode({'teks': teks}),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return PesanChat.fromJson(decoded);
  }

  Future<PesanChat> editChatMessage({
    required int pesanId,
    required String teks,
    required String token,
  }) async {
    final response = await _client.patch(
      _uri('$reservasiPrefix/api/chat/$pesanId/'),
      headers: _authHeaders(token, jsonBody: true),
      body: jsonEncode({'teks': teks}),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return PesanChat.fromJson(decoded);
  }

  Future<void> deleteChatMessage({
    required int pesanId,
    required String token,
  }) async {
    final response = await _client.delete(
      _uri('$reservasiPrefix/api/chat/$pesanId/'),
      headers: _authHeaders(token),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, response.body);
  }
}
