import 'package:nebengkui_mobile/profile/utils/formatters.dart';

/// Model profil pengguna sesuai response `GET /api/v1/profile/`.
///
/// Beberapa field ringkasan (saldo, tanggal bergabung, jumlah tebengan, dan
/// progres reward) bersifat opsional agar model tetap bisa membaca response
/// deployment lama yang belum memiliki field tersebut.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.email,
    required this.npm,
    required this.phoneNumber,
    required this.faculty,
    required this.bio,
    required this.profilePicture,
    required this.rewardPoints,
    required this.balance,
    required this.isDriver,
    required this.isActive,
    required this.dateJoined,
    required this.rideCount,
    required this.co2Saved,
    required this.statusDisplay,
    required this.roleDisplay,
    required this.exchangeLots,
    required this.pointsToNext,
    required this.progressPercent,
    required this.pointsPerExchange,
    required this.rupiahPerExchange,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rewardPoints = _asInt(json['reward_points']);
    final pointsPerExchange = _positiveInt(json['points_per_exchange'], 100);
    final remainder = rewardPoints % pointsPerExchange;
    final rideCount = _asInt(json['ride_count']);
    final isActive = _asBool(json['is_active'], fallback: true);
    final isDriver = _asBool(json['is_driver']);
    final balance = _asInt(json['balance']);
    final firstName = _asString(json['first_name']);
    final lastName = _asString(json['last_name']);
    final username = _asString(json['username']);
    final fullName = _asString(json['full_name']).trim();
    final nameFromParts = <String>[
      firstName.trim(),
      lastName.trim(),
    ].where((part) => part.isNotEmpty).join(' ');

    return UserProfile(
      id: _asInt(json['id']),
      username: username,
      firstName: firstName,
      lastName: lastName,
      fullName: fullName.isEmpty
          ? (nameFromParts.isEmpty ? username : nameFromParts)
          : fullName,
      email: _asString(json['email']),
      npm: _asString(json['npm']),
      phoneNumber: _asString(json['phone_number']),
      faculty: _asString(json['faculty']),
      bio: _asString(json['bio']),
      profilePicture: _asString(json['profile_picture']),
      rewardPoints: rewardPoints,
      balance: balance,
      isDriver: isDriver,
      isActive: isActive,
      dateJoined: _asDateTime(json['date_joined']),
      rideCount: rideCount,
      co2Saved: _asDouble(json['co2_saved'], fallback: rideCount * 0.5),
      statusDisplay: _asString(
        json['status_display'],
        fallback: isActive ? 'Aktif' : 'Nonaktif',
      ),
      roleDisplay: _asString(
        json['role_display'],
        fallback: isDriver ? 'Pemberi & pencari tebengan' : 'Pencari tebengan',
      ),
      exchangeLots: _asInt(
        json['exchange_lots'],
        fallback: rewardPoints ~/ pointsPerExchange,
      ),
      pointsToNext: _asInt(
        json['points_to_next'],
        fallback: pointsPerExchange - remainder,
      ),
      progressPercent: _asInt(
        json['progress_percent'],
        fallback: remainder * 100 ~/ pointsPerExchange,
      ),
      pointsPerExchange: pointsPerExchange,
      rupiahPerExchange: _positiveInt(json['rupiah_per_exchange'], 5000),
    );
  }

  final int id;
  final String username;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final String npm;
  final String phoneNumber;
  final String faculty;
  final String bio;
  final String profilePicture;
  final int rewardPoints;
  final int balance;
  final bool isDriver;
  final bool isActive;
  final DateTime? dateJoined;
  final int rideCount;
  final double co2Saved;
  final String statusDisplay;
  final String roleDisplay;
  final int exchangeLots;
  final int pointsToNext;
  final int progressPercent;
  final int pointsPerExchange;
  final int rupiahPerExchange;

  String get displayName => fullName.trim().isEmpty ? username : fullName;
  String get initials => initialsFromName(displayName);
  String get joinedDisplay => formatJoinedDate(dateJoined);
  String get balanceDisplay => formatRupiah(balance);
  String get npmDisplay => npm.trim().isEmpty ? '-' : npm;
  String get co2SavedValue => formatKilograms(co2Saved);

  /// Nilai 0..1 untuk progress bar penukaran poin.
  double get exchangeProgress => progressPercent.clamp(0, 100).toDouble() / 100;

  /// Catatan footer kartu reward, mengikuti aturan `users.rewards.eco_state`.
  String get rewardNote {
    if (exchangeLots > 0) {
      return 'Kamu punya $exchangeLots paket siap ditukar. '
          'Maksimal $exchangeLots paket dengan poinmu sekarang.';
    }
    return 'Butuh $pointsToNext poin lagi untuk penukaran berikutnya.';
  }
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

int _positiveInt(dynamic value, int fallback) {
  final parsed = _asInt(value, fallback: fallback);
  return parsed > 0 ? parsed : fallback;
}

double _asDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

bool _asBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return fallback;
}

String _asString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final text = value.toString();
  return text.isEmpty ? fallback : text;
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
