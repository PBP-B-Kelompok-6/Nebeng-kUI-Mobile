import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show ChangeNotifier, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:nebengkui_mobile/auth/services/client_io.dart'
    if (dart.library.js_interop) 'package:nebengkui_mobile/auth/services/client_web.dart';
import 'package:nebengkui_mobile/config.dart';

/// Error dari proses login/register/logout yang bisa langsung ditampilkan.
class AuthException implements Exception {
  const AuthException(
    this.statusCode,
    this.message, {
    this.fieldErrors = const <String, String>{},
  });

  final int statusCode;
  final String message;

  /// Error per field dari server, contoh `{'username': 'Sudah dipakai.'}`.
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'AuthException($statusCode): $message';
}

/// Satu-satunya pemegang sesi login untuk seluruh aplikasi.
///
/// - Android/iOS/desktop: cookie `sessionid` dibaca dari header `set-cookie`
///   lalu dikirim manual di setiap request.
/// - Web (Chrome): cookie diurus browser (`withCredentials`), Dart tidak bisa
///   membacanya, jadi status login dicatat lewat flag.
///
/// Modul lain (Profil, Reservasi, dst.) cukup memakai [client], [uri], dan
/// [headers] dari service ini supaya otomatis ikut sesi yang sama.
class AuthService extends ChangeNotifier {
  AuthService({http.Client? client, String baseUrl = apiBaseUrl})
    : client = client ?? createClient(),
      _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

  static final AuthService instance = AuthService();

  final http.Client client;
  final String _baseUrl;

  static const Duration _timeout = Duration(seconds: 25);

  String? _sessionCookie;
  bool _webSession = false;
  String? _username;

  bool get isLoggedIn => _webSession || (_sessionCookie?.isNotEmpty ?? false);
  String? get username => _username;

  Uri uri(String path) => Uri.parse('$_baseUrl$path');

  /// Header standar untuk request yang butuh login.
  Map<String, String> headers({bool json = false}) {
    return <String, String>{
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json; charset=UTF-8',
      if (!kIsWeb && (_sessionCookie?.isNotEmpty ?? false))
        'Cookie': 'sessionid=$_sessionCookie',
    };
  }

  /// `POST /api/v1/auth/login/`
  Future<void> login(String username, String password) async {
    final response = await _post(authLoginPath, <String, dynamic>{
      'username': username,
      'password': password,
    });

    if (kIsWeb) {
      _webSession = true;
    } else {
      final cookie = _extractSessionCookie(response);
      if (cookie == null) {
        throw const AuthException(
          500,
          'Login berhasil, tetapi cookie sesi tidak diterima dari server.',
        );
      }
      _sessionCookie = cookie;
    }

    _username = _readString(response.body, 'username') ?? username;
    notifyListeners();
  }

  /// `POST /api/v1/auth/register/`. Mengembalikan username yang terdaftar.
  /// Register tidak otomatis login, sama seperti perilaku server.
  Future<String> register({
    required String username,
    required String email,
    required String password1,
    required String password2,
    String firstName = '',
    String lastName = '',
    String npm = '',
  }) async {
    final response = await _post(authRegisterPath, <String, dynamic>{
      'username': username,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'npm': npm,
      'password1': password1,
      'password2': password2,
    });
    return _readString(response.body, 'username') ?? username;
  }

  /// `POST /api/v1/auth/logout/`. Sesi lokal selalu dibersihkan, walaupun
  /// request ke server gagal.
  Future<void> logout() async {
    try {
      await _post(authLogoutPath, const <String, dynamic>{});
    } finally {
      clearSession();
    }
  }

  /// Dipanggil saat server menjawab 401/403 supaya status login ikut direset.
  void clearSession() {
    final wasLoggedIn = isLoggedIn;
    _sessionCookie = null;
    _webSession = false;
    _username = null;
    if (wasLoggedIn) notifyListeners();
  }

  /// Untuk pengujian atau memulihkan sesi yang disimpan sebelumnya.
  void restoreSession(String sessionCookie, {String? username}) {
    _sessionCookie = sessionCookie;
    _username = username;
    notifyListeners();
  }

  Future<http.Response> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await client
          .post(uri(path), headers: headers(json: true), body: jsonEncode(body))
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _errorFromResponse(response);
      }
      return response;
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException(
        0,
        'Server terlalu lama merespons. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const AuthException(
        0,
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    } catch (error) {
      throw AuthException(0, 'Tidak dapat terhubung ke server. ($error)');
    }
  }

  AuthException _errorFromResponse(http.Response response) {
    var message = '';
    final fieldErrors = <String, String>{};

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        for (final key in const ['message', 'detail', 'error']) {
          final value = decoded[key];
          if (value is String && value.trim().isNotEmpty) {
            message = value.trim();
            break;
          }
        }
        final errors = decoded['errors'];
        if (errors is Map) {
          errors.forEach((key, value) {
            final text = _firstText(value);
            if (text != null) fieldErrors['$key'] = text;
          });
        }
      }
    } catch (_) {
      // Bukan JSON (misalnya halaman HTML error): pakai pesan bawaan.
    }

    if (message.isEmpty) {
      message = fieldErrors.isNotEmpty
          ? 'Periksa kembali data yang kamu isi.'
          : 'Terjadi kesalahan (status ${response.statusCode}).';
    }
    return AuthException(
      response.statusCode,
      message,
      fieldErrors: fieldErrors,
    );
  }

  String? _firstText(dynamic value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is List && value.isNotEmpty) return _firstText(value.first);
    return null;
  }

  String? _readString(String body, String key) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded[key] is String) {
        return decoded[key] as String;
      }
    } catch (_) {}
    return null;
  }

  String? _extractSessionCookie(http.Response response) {
    final rawCookie = response.headers['set-cookie'];
    if (rawCookie == null || rawCookie.isEmpty) return null;

    final match = RegExp(r'(?:^|[,\s])sessionid=([^;,\s]+)')
        .firstMatch(rawCookie);
    return match?.group(1);
  }
}
