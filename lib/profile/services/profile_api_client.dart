import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/config.dart';
import 'package:nebengkui_mobile/profile/models/profile_bundle.dart';
import 'package:nebengkui_mobile/profile/models/user_profile.dart';
import 'package:nebengkui_mobile/profile/models/vehicle.dart';

/// Error dari web service (atau dari koneksi) yang bisa ditampilkan ke UI.
class ProfileApiException implements Exception {
  const ProfileApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'ProfileApiException($statusCode): $message';
}

class RedeemResult {
  const RedeemResult({required this.profile, required this.message});

  final UserProfile profile;
  final String message;
}

/// Client HTTP untuk modul Profil, Kendaraan, dan Reward.
///
/// Pola yang diambil dari `myportofolio_mobile`:
/// - satu service terpusat untuk seluruh request,
/// - `fromJson` di model,
/// - exception bertipe untuk error HTTP,
/// - loading/error ditangani oleh pemanggil.
class ProfileApiClient {
  /// Sesi login, base URL, dan HTTP client diambil dari [AuthService] sehingga
  /// semua modul memakai satu sesi yang sama.
  ProfileApiClient({
    AuthService? auth,
    http.Client? client,
    String? sessionCookie,
  }) : _auth = auth ?? AuthService.instance,
       _client = client ?? (auth ?? AuthService.instance).client {
    if (sessionCookie != null && sessionCookie.isNotEmpty) {
      _auth.restoreSession(sessionCookie);
    }
  }

  /// Dipakai halaman secara default agar sesi bertahan ketika pengguna
  /// berpindah halaman selama aplikasi masih berjalan.
  static final ProfileApiClient instance = ProfileApiClient();

  final AuthService _auth;
  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 25);

  bool get hasSession => _auth.isLoggedIn;

  Uri _uri(String path) => _auth.uri(path);

  Map<String, String> _headers({bool json = false}) =>
      _auth.headers(json: json);

  /// Login lewat [AuthService] (`POST /api/v1/auth/login/`).
  Future<void> login(String username, String password) async {
    try {
      await _auth.login(username, password);
    } on AuthException catch (error) {
      throw ProfileApiException(error.statusCode, error.message);
    }
  }

  Future<void> logout() async {
    try {
      await _auth.logout();
    } on AuthException catch (error) {
      throw ProfileApiException(error.statusCode, error.message);
    }
  }

  Future<ProfileBundle> fetchProfileBundle() async {
    final results = await Future.wait<Object>([
      fetchProfile(),
      fetchVehicles(),
    ]);

    return ProfileBundle(
      profile: results[0] as UserProfile,
      vehicles: results[1] as List<Vehicle>,
    );
  }

  Future<UserProfile> fetchProfile() async {
    final response = await _request(
      () => _client.get(_uri(profilePath), headers: _headers()),
    );
    _ensureSuccess(response);
    return UserProfile.fromJson(_decodeMap(response.body));
  }

  Future<UserProfile> updateProfile(Map<String, dynamic> payload) async {
    final response = await _request(
      () => _client.patch(
        _uri(profilePath),
        headers: _headers(json: true),
        body: jsonEncode(payload),
      ),
    );
    _ensureSuccess(response);
    return UserProfile.fromJson(_decodeMap(response.body));
  }

  Future<List<Vehicle>> fetchVehicles() async {
    final response = await _request(
      () => _client.get(_uri(vehiclesPath), headers: _headers()),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const ProfileApiException(
        500,
        'Format daftar kendaraan dari server tidak valid.',
      );
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Vehicle.fromJson)
        .toList();
  }

  Future<Vehicle> createVehicle(Map<String, dynamic> payload) async {
    final response = await _request(
      () => _client.post(
        _uri(vehiclesPath),
        headers: _headers(json: true),
        body: jsonEncode(payload),
      ),
    );
    _ensureSuccess(response);
    return Vehicle.fromJson(_decodeMap(response.body));
  }

  Future<Vehicle> updateVehicle(
    int vehicleId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _request(
      () => _client.patch(
        _uri('$vehiclesPath$vehicleId/'),
        headers: _headers(json: true),
        body: jsonEncode(payload),
      ),
    );
    _ensureSuccess(response);
    return Vehicle.fromJson(_decodeMap(response.body));
  }

  Future<void> deleteVehicle(int vehicleId) async {
    final response = await _request(
      () =>
          _client.delete(_uri('$vehiclesPath$vehicleId/'), headers: _headers()),
    );
    _ensureSuccess(response);
  }

  /// `POST /api/v1/rewards/redeem/` dengan body `{"lots": 1}`.
  Future<RedeemResult> redeemPoints(int lots) async {
    final response = await _request(
      () => _client.post(
        _uri(redeemPath),
        headers: _headers(json: true),
        body: jsonEncode(<String, dynamic>{'lots': lots}),
      ),
    );
    _ensureSuccess(response);

    final decoded = _decodeMap(response.body);
    final profileJson = decoded['profile'];
    final message = _asText(
      decoded['message'],
      fallback: 'Penukaran berhasil.',
    );

    if (profileJson is Map<String, dynamic>) {
      return RedeemResult(
        profile: UserProfile.fromJson(profileJson),
        message: message,
      );
    }

    // Jaga kompatibilitas kalau server hanya mengembalikan state ringkas.
    return RedeemResult(profile: await fetchProfile(), message: message);
  }

  Future<http.Response> _request(Future<http.Response> Function() send) async {
    try {
      return await send().timeout(_timeout);
    } on TimeoutException {
      throw const ProfileApiException(
        0,
        'Server terlalu lama merespons. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const ProfileApiException(
        0,
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    } catch (error) {
      throw ProfileApiException(0, 'Tidak dapat terhubung ke server. ($error)');
    }
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    // Sesi sudah tidak berlaku di server: samakan status login di aplikasi.
    if (response.statusCode == 401 || response.statusCode == 403) {
      _auth.clearSession();
    }

    final message = _messageFromBody(response.body);
    throw ProfileApiException(
      response.statusCode,
      message.isEmpty
          ? 'Terjadi kesalahan (status ${response.statusCode}).'
          : message,
    );
  }

  Map<String, dynamic> _decodeMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ProfileApiException(500, 'Format response server tidak valid.');
  }

  String _messageFromBody(String body) {
    if (body.trim().isEmpty) return '';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        return _messageFromMap(decoded);
      }
      if (decoded is List && decoded.isNotEmpty) {
        return decoded.first.toString();
      }
      if (decoded is String) {
        return decoded;
      }
    } catch (_) {
      // Bukan JSON: tampilkan potongan body seperlunya.
    }
    return body.trim();
  }

  String _messageFromMap(Map<dynamic, dynamic> map) {
    for (final key in const ['message', 'detail', 'error']) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    final errors = map['errors'];
    if (errors is Map) {
      final nested = _messageFromMap(errors);
      if (nested.isNotEmpty) return nested;
    }

    for (final value in map.values) {
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is List && value.isNotEmpty) {
        final first = value.first;
        if (first is String && first.trim().isNotEmpty) {
          return first.trim();
        }
      }
      if (value is Map) {
        final nested = _messageFromMap(value);
        if (nested.isNotEmpty) return nested;
      }
    }
    return '';
  }

  String _asText(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }
}
