import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/config.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/services/profile_api_client.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_login_view.dart';
import 'package:nebengkui_mobile/reservasi/models/pesan_chat.dart';
import 'package:nebengkui_mobile/reservasi/models/reservasi.dart';

/// ============================================================================
/// INTEGRASI ANTAR-MODUL
/// ============================================================================
/// Bagian Users/Config sudah tersambung ke [AuthService] dan `config.dart`.
/// Yang masih placeholder hanya halaman Peta (modul Maps).
class ReservasiTeamPlaceholder {
  const ReservasiTeamPlaceholder._();

  /// Diambil dari konfigurasi bersama (`lib/config.dart`).
  static const String baseUrl = apiBaseUrl;

  /// Tidak dipakai lagi: autentikasi memakai sesi dari [AuthService], bukan
  /// token. Getter dibiarkan supaya kode lama yang memanggilnya tetap compile.
  static String? get authToken => null;

  /// Username user yang sedang login (dari modul Users), `null` kalau belum
  /// login. Dipakai UI untuk membedakan Driver vs Penumpang dan posisi chat.
  static String? get currentUsername => AuthService.instance.username;

  /// `true` kalau user sudah login lewat [AuthService].
  static bool get isAuthenticated => AuthService.instance.isLoggedIn;

  /// Foto profil: API reservasi hanya mengirim path/URL foto per pesan. Kalau
  /// kosong, avatar otomatis menampilkan inisial huruf pertama username.
  static String? resolveProfilePhotoUrl(
    String username, {
    String? apiPhotoUrl,
  }) {
    if (apiPhotoUrl == null || apiPhotoUrl.trim().isEmpty) return null;
    if (apiPhotoUrl.startsWith('http://') ||
        apiPhotoUrl.startsWith('https://')) {
      return apiPhotoUrl;
    }
    return '$baseUrl$apiPhotoUrl';
  }

  /// Membuka halaman Login (tampilan ungu dari modul Profil). Setelah halaman
  /// ditutup, cek [isAuthenticated] untuk tahu apakah login berhasil, lalu
  /// muat ulang data.
  static Future<void> openLoginScreen(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => Scaffold(
          backgroundColor: ProfileColors.background,
          appBar: AppBar(
            title: const Text('Masuk'),
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
          ),
          body: SafeArea(
            child: ProfileLoginView(
              api: ProfileApiClient.instance,
              onLoggedIn: () => Navigator.of(context).pop(true),
            ),
          ),
        ),
      ),
    );
  }

  /// TODO (Modul `maps`): Ganti isi method ini dengan Navigator.push menuju
  /// halaman Peta yang dibuat oleh anggota tim modul `maps`, sambil meneruskan
  /// parameter `titikJemput` dan `destination` dari reservasi yang diklik.
  static Future<void> openMapScreen(
    BuildContext context, {
    required String titikJemput,
    required String destination,
    int? reservasiId,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.map_outlined, color: Color(0xFF0D7A6B)),
            SizedBox(width: 8),
            Expanded(child: Text('Integrasi Halaman Peta')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Halaman Peta dikerjakan oleh modul Maps. Data rute dari reservasi ini siap diteruskan:',
            ),
            const SizedBox(height: 12),
            Text('• Titik Jemput: $titikJemput'),
            const SizedBox(height: 4),
            Text('• Titik Tujuan: ${destination.isEmpty ? '-' : destination}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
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
  /// Secara default memakai sesi login dari [AuthService] (cookie sesi, bukan
  /// token). Parameter `token` di tiap method tetap diterima: kalau diisi,
  /// request memakai header `Authorization: Token ...`.
  ReservasiService({
    http.Client? client,
    this.baseUrl = ReservasiTeamPlaceholder.baseUrl,
    AuthService? auth,
  }) : _auth = auth ?? AuthService.instance,
       _client = client ?? (auth ?? AuthService.instance).client;

  final AuthService _auth;
  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('$baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) return base;
    return base.replace(queryParameters: queryParameters);
  }

  bool _hasToken(String? token) => token != null && token.trim().isNotEmpty;

  /// Gagal lebih awal kalau belum login, tanpa perlu menunggu jawaban server.
  void _requireLogin(String? token) {
    if (_hasToken(token) || _auth.isLoggedIn) return;
    throw const ReservasiApiException(
      401,
      'Silakan masuk terlebih dahulu untuk memakai fitur reservasi.',
    );
  }

  Map<String, String> _headers({String? token, bool jsonBody = false}) {
    if (_hasToken(token)) {
      return {
        'Accept': 'application/json',
        'Authorization': 'Token ${token!.trim()}',
        if (jsonBody) 'Content-Type': 'application/json; charset=UTF-8',
      };
    }
    return _auth.headers(json: jsonBody);
  }

  /// GET `/api/reservasi/` (atau `/api/reservasi/?all=true`)
  Future<List<Reservasi>> getReservasiList({
    bool includeAll = true,
    String? token,
  }) async {
    _requireLogin(token);
    final response = await _client.get(
      _uri('/api/reservasi/', includeAll ? const {'all': 'true'} : null),
      headers: _headers(token: token),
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
    _requireLogin(token);
    final body = <String, dynamic>{
      if (titikJemput != null && titikJemput.trim().isNotEmpty)
        'titik_jemput': titikJemput.trim(),
      if (waktuJemput != null && waktuJemput.trim().isNotEmpty)
        'waktu_jemput': waktuJemput.trim(),
    };

    final response = await _client.post(
      _uri('/api/reservasi/join/$postId/'),
      headers: _headers(token: token, jsonBody: true),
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
    _requireLogin(token);
    final response = await _client.post(
      _uri('/api/reservasi/$reservasiId/decide/'),
      headers: _headers(token: token, jsonBody: true),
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
    _requireLogin(token);
    final response = await _client.post(
      _uri('/api/reservasi/$reservasiId/selesaikan/'),
      headers: _headers(token: token),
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
    _requireLogin(token);
    final response = await _client.get(
      _uri('/api/reservasi/$reservasiId/chat/'),
      headers: _headers(token: token),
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
    _requireLogin(token);
    final response = await _client.post(
      _uri('/api/reservasi/$reservasiId/chat/'),
      headers: _headers(token: token, jsonBody: true),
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
    _requireLogin(token);
    final response = await _client.patch(
      _uri('/api/chat/$pesanId/'),
      headers: _headers(token: token, jsonBody: true),
      body: jsonEncode({'teks': teks}),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return PesanChat.fromJson(decoded);
  }

  /// DELETE `/api/chat/<pesanId>/`
  Future<void> deleteChatMessage({required int pesanId, String? token}) async {
    _requireLogin(token);
    final response = await _client.delete(
      _uri('/api/chat/$pesanId/'),
      headers: _headers(token: token),
    );
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    // Sesi sudah tidak berlaku di server: samakan status login di aplikasi.
    if (response.statusCode == 401) {
      _auth.clearSession();
    }
    throw ReservasiApiException(response.statusCode, response.body);
  }
}
