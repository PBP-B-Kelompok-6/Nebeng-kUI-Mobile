import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/reservasi/models/pesan_chat.dart';
import 'package:nebengkui_mobile/reservasi/models/reservasi.dart';

/// ============================================================================
/// PLACEHOLDER INTEGRASI ANTAR-MODUL (Dikerjakan oleh anggota tim lain)
/// ============================================================================
/// Setelah modul `users` selesai digabungkan ke repositori, cukup ganti isi
/// properti dan method di bawah ini tanpa perlu mengubah layar reservasi/chat.
class ReservasiTeamPlaceholder {
  const ReservasiTeamPlaceholder._();

  /// TODO (Konfigurasi Global Tim): Ambil baseUrl dari config proyek bersama
  /// jika tim sudah membuat konstanta URL terpusat.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  /// TODO (Modul `users`): Ganti nilai null ini dengan token autentikasi user
  /// yang sedang login (misalnya dari provider/storage milik modul `users`).
  /// Untuk pengujian lokal mandiri sebelum modul `users` siap, nilai ini bisa
  /// diisi sementara dengan token DRF dari database.
  static String? get authToken => null;

  /// TODO (Modul `users`): Ganti nilai null ini dengan username user yang
  /// sedang login agar UI dapat membedakan peran Driver vs Penumpang serta
  /// posisi gelembung chat (kanan untuk pengirim, kiri untuk lawan bicara).
  static String? get currentUsername => null;

  static bool get isAuthenticated =>
      authToken != null && authToken!.trim().isNotEmpty;

  /// TODO (Modul `users`): Ganti isi method ini dengan Navigator.push menuju
  /// halaman Login yang dibuat oleh anggota tim modul `users`.
  static Future<void> openLoginScreen(BuildContext context) async {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Placeholder: Halaman Login dikerjakan oleh modul Users.',
          ),
        ),
      );
  }
}

class ReservasiApiException implements Exception {
  const ReservasiApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  String get readableMessage {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map<String, dynamic>) {
        if (decoded['detail'] != null) return decoded['detail'].toString();
        if (decoded['message'] != null) return decoded['message'].toString();
        if (decoded['error'] != null) return decoded['error'].toString();
      }
    } catch (_) {
      // Abaikan jika respons bukan JSON
    }
    return message;
  }

  @override
  String toString() => 'ReservasiApiException($statusCode): $readableMessage';
}

class ReservasiService {
  ReservasiService({
    http.Client? client,
    this.baseUrl = ReservasiTeamPlaceholder.baseUrl,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('$baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) return base;
    return base.replace(queryParameters: queryParameters);
  }

  Map<String, String> _headers(String token, {bool jsonBody = false}) {
    return {
      'Accept': 'application/json',
      'Authorization': 'Token $token',
      if (jsonBody) 'Content-Type': 'application/json; charset=UTF-8',
    };
  }

  String _resolveToken(String? overrideToken) {
    final token = overrideToken ?? ReservasiTeamPlaceholder.authToken;
    if (token == null || token.trim().isEmpty) {
      throw const ReservasiApiException(
        401,
        'Token autentikasi belum tersedia (menunggu integrasi modul Users).',
      );
    }
    return token;
  }

  /// GET /api/reservasi/ (atau /api/reservasi/?all=true)
  Future<List<Reservasi>> getReservasiList({
    bool includeAll = true,
    String? token,
  }) async {
    final activeToken = _resolveToken(token);
    final response = await _client.get(
      _uri('/api/reservasi/', includeAll ? const {'all': 'true'} : null),
      headers: _headers(activeToken),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => Reservasi.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// POST `/api/reservasi/join/<postId>/`
  /// TODO (Modul `forum`): Method ini siap dipanggil dari tombol "Nebeng"
  /// pada halaman detail postingan yang dikerjakan anggota tim modul `forum`.
  Future<Reservasi> joinPost({
    required int postId,
    String? titikJemput,
    String? waktuJemput,
    String? token,
  }) async {
    final activeToken = _resolveToken(token);
    final body = <String, dynamic>{
      if (titikJemput != null && titikJemput.trim().isNotEmpty)
        'titik_jemput': titikJemput.trim(),
      if (waktuJemput != null && waktuJemput.trim().isNotEmpty)
        'waktu_jemput': waktuJemput.trim(),
    };

    final response = await _client.post(
      _uri('/api/reservasi/join/$postId/'),
      headers: _headers(activeToken, jsonBody: true),
      body: jsonEncode(body),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Reservasi.fromJson(decoded);
  }

  /// POST `/api/reservasi/<reservasiId>/decide/`
  Future<Reservasi> decideReservasi({
    required int reservasiId,
    required String action,
    String? token,
  }) async {
    final activeToken = _resolveToken(token);
    final response = await _client.post(
      _uri('/api/reservasi/$reservasiId/decide/'),
      headers: _headers(activeToken, jsonBody: true),
      body: jsonEncode({'action': action}),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Reservasi.fromJson(decoded);
  }

  /// POST `/api/reservasi/<reservasiId>/selesaikan/`
  Future<Reservasi> selesaikanReservasi({
    required int reservasiId,
    String? token,
  }) async {
    final activeToken = _resolveToken(token);
    final response = await _client.post(
      _uri('/api/reservasi/$reservasiId/selesaikan/'),
      headers: _headers(activeToken),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Reservasi.fromJson(decoded);
  }

  /// GET `/api/reservasi/<reservasiId>/chat/`
  Future<List<PesanChat>> getChatMessages({
    required int reservasiId,
    String? token,
  }) async {
    final activeToken = _resolveToken(token);
    final response = await _client.get(
      _uri('/api/reservasi/$reservasiId/chat/'),
      headers: _headers(activeToken),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => PesanChat.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// POST `/api/reservasi/<reservasiId>/chat/`
  Future<PesanChat> sendChatMessage({
    required int reservasiId,
    required String teks,
    String? token,
  }) async {
    final activeToken = _resolveToken(token);
    final response = await _client.post(
      _uri('/api/reservasi/$reservasiId/chat/'),
      headers: _headers(activeToken, jsonBody: true),
      body: jsonEncode({'teks': teks}),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return PesanChat.fromJson(decoded);
  }

  /// PATCH `/api/chat/<pesanId>/`
  Future<PesanChat> editChatMessage({
    required int pesanId,
    required String teks,
    String? token,
  }) async {
    final activeToken = _resolveToken(token);
    final response = await _client.patch(
      _uri('/api/chat/$pesanId/'),
      headers: _headers(activeToken, jsonBody: true),
      body: jsonEncode({'teks': teks}),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return PesanChat.fromJson(decoded);
  }

  /// DELETE `/api/chat/<pesanId>/`
  Future<void> deleteChatMessage({required int pesanId, String? token}) async {
    final activeToken = _resolveToken(token);
    final response = await _client.delete(
      _uri('/api/chat/$pesanId/'),
      headers: _headers(activeToken),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ReservasiApiException(response.statusCode, response.body);
  }
}
