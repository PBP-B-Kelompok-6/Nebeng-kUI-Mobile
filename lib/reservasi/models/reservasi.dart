class Reservasi {
  const Reservasi({
    required this.id,
    this.tebengan,
    required this.penumpang,
    required this.penumpangUsername,
    this.driverUsername,
    this.penumpangFoto,
    this.driverFoto,
    this.pickupPoint = '',
    this.destination = '',
    required this.status,
    required this.chatUnlocked,
    required this.titikJemput,
    required this.waktuJemput,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Reservasi.fromJson(Map<String, dynamic> json) {
    return Reservasi(
      id: json['id'] as int,
      tebengan: json['tebengan'] as int?,
      penumpang: json['penumpang'] as int,
      penumpangUsername: (json['penumpang_username'] as String?) ?? '',
      driverUsername: json['driver_username'] as String?,
      penumpangFoto:
          (json['penumpang_foto'] ?? json['penumpang_avatar']) as String?,
      driverFoto: (json['driver_foto'] ?? json['driver_avatar']) as String?,
      pickupPoint: (json['pickup_point'] as String?) ?? '',
      destination: (json['destination'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'MENUNGGU',
      chatUnlocked: (json['chat_unlocked'] as bool?) ?? false,
      titikJemput: (json['titik_jemput'] as String?) ?? '-',
      waktuJemput: (json['waktu_jemput'] as String?) ?? '',
      createdAt: (json['created_at'] as String?) ?? '',
      updatedAt: (json['updated_at'] as String?) ?? '',
    );
  }

  final int id;
  final int? tebengan;
  final int penumpang;
  final String penumpangUsername;
  final String? driverUsername;
  final String? penumpangFoto;
  final String? driverFoto;
  final String pickupPoint;
  final String destination;
  final String status;
  final bool chatUnlocked;
  final String titikJemput;
  final String waktuJemput;
  final String createdAt;
  final String updatedAt;

  bool isDriver(String? currentUsername) {
    if (currentUsername == null || currentUsername.isEmpty) return false;
    return driverUsername == currentUsername;
  }

  String partnerUsername(String? currentUsername) {
    if (isDriver(currentUsername)) {
      return penumpangUsername.isEmpty ? 'Penumpang' : penumpangUsername;
    }
    return (driverUsername == null || driverUsername!.isEmpty)
        ? 'Driver'
        : driverUsername!;
  }

  String? partnerFotoUrl(String? currentUsername) {
    return isDriver(currentUsername) ? penumpangFoto : driverFoto;
  }

  String partnerTitle(String? currentUsername) {
    final name = partnerUsername(currentUsername);
    return isDriver(currentUsername) ? '$name (Penumpang)' : '$name (Driver)';
  }

  /// Mengutamakan titik jemput spesifik reservasi; jika kosong/'-', gunakan pickup_point rute.
  String get effectiveTitikJemput {
    final cleanTitik = titikJemput.trim();
    if (cleanTitik.isNotEmpty && cleanTitik != '-') {
      return cleanTitik;
    }
    return pickupPoint.trim().isNotEmpty ? pickupPoint.trim() : '-';
  }

  String get ruteLabel {
    if (pickupPoint.isEmpty && destination.isEmpty) {
      return tebengan != null ? 'Tebengan #$tebengan' : 'Rute tidak tersedia';
    }
    final asal = pickupPoint.isEmpty ? '-' : pickupPoint;
    final tujuan = destination.isEmpty ? '-' : destination;
    return '$asal → $tujuan';
  }

  String get formattedWaktuJemput {
    final parsed = DateTime.tryParse(waktuJemput);
    if (parsed == null) return waktuJemput;
    final local = parsed.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final day = local.day.toString().padLeft(2, '0');
    final month = months[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day $month${local.year}, $hour:$minute';
  }
}
