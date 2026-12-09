import 'package:flutter/foundation.dart' show kIsWeb;
/// Alamat web service Nebeng-kUI.
///
/// Default memakai deployment PWS yang tercatat di README proyek. Saat
/// menjalankan backend lokal, override lewat:
///
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`
///
/// (`10.0.2.2` adalah alamat host dari Android emulator.)
// const String apiBaseUrl = String.fromEnvironment(
//   'API_BASE_URL',
//   defaultValue: 'https://muhammad-ridho52-nebengkui.pws.cs.ui.ac.id',
// );
const String apiBaseUrl = 'http://localhost:8000';

/// Endpoint Django REST Framework untuk modul Profil & Reward.
/// Diambil dari `Nebeng-kUI/users/api_urls.py` dengan prefix `/api/v1/`.
const String authRegisterPath = '/api/v1/auth/register/';
const String authLoginPath = '/api/v1/auth/login/';
const String authLogoutPath = '/api/v1/auth/logout/';
const String profilePath = '/api/v1/profile/';
const String vehiclesPath = '/api/v1/vehicles/';
const String redeemPath = '/api/v1/rewards/redeem/';
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000',
);

/// Reservasi
const String reservasiApiPrefix = '';
