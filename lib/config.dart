import 'package:flutter/foundation.dart' show kIsWeb;

/// Alamat web service Nebeng-kUI.
///
/// Default (backend lokal):
/// - Chrome/web       -> http://localhost:8000
/// - Android emulator -> http://10.0.2.2:8000 (alamat host dari emulator)
///
/// Untuk menimpa, termasuk memakai deployment PWS:
/// `flutter run --dart-define=API_BASE_URL=https://muhammad-ridho52-nebengkui.pws.cs.ui.ac.id`
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000',
);

/// Endpoint Django REST Framework.
/// Diambil dari `Nebeng-kUI/users/api_urls.py` dengan prefix `/api/v1/`.
const String authRegisterPath = '/api/v1/auth/register/';
const String authLoginPath = '/api/v1/auth/login/';
const String authLogoutPath = '/api/v1/auth/logout/';
const String profilePath = '/api/v1/profile/';
const String vehiclesPath = '/api/v1/vehicles/';
const String redeemPath = '/api/v1/rewards/redeem/';

// Untuk modul maps
const String titikPath = '/api/v1/maps/titik/';
const String catatanPath = '/api/v1/maps/catatan/';

/// Dipakai modul Reservasi.
const String reservasiApiPrefix = '';
