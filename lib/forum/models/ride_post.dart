/// Memformat waktu lokal menjadi `DD/MM/YYYY HH:mm`.
String formatForumDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}

/// Post tebengan dari API forum Django (`/api/forum/posts/`).
class RidePost {
  const RidePost({
    required this.id,
    required this.author,
    required this.pickupPoint,
    required this.destination,
    required this.departureTime,
    required this.maxQuota,
    this.filledQuota = 0,
    this.seatsLeft = 0,
    this.status = 'aktif',
    this.notes = '',
    this.createdAt,
    this.isMine = false,
    this.myReservationStatus,
    this.pendingCount = 0,
  });

  factory RidePost.fromJson(Map<String, dynamic> json) {
    return RidePost(
      id: json['id'] as int,
      author: json['author'] as String? ?? '',
      pickupPoint: json['pickup_point'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      departureTime: DateTime.parse(json['departure_time'] as String),
      maxQuota: json['max_quota'] as int? ?? 1,
      filledQuota: json['filled_quota'] as int? ?? 0,
      seatsLeft: json['seats_left'] as int? ?? 0,
      status: json['status'] as String? ?? 'aktif',
      notes: json['notes'] as String? ?? '',
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      isMine: json['is_mine'] as bool? ?? false,
      myReservationStatus: json['my_reservation_status'] as String?,
      pendingCount: json['pending_count'] as int? ?? 0,
    );
  }

  final int id;
  final String author;
  final String pickupPoint;
  final String destination;
  final DateTime departureTime;
  final int maxQuota;
  final int filledQuota;
  final int seatsLeft;
  final String status;
  final String notes;
  final DateTime? createdAt;

  /// True jika post ini dibuat oleh akun yang sedang login.
  final bool isMine;

  /// Status reservasi akun yang login pada post ini (mis. `MENUNGGU`), atau null.
  final String? myReservationStatus;

  /// Jumlah permintaan Join yang menunggu (hanya terisi untuk pemilik post).
  final int pendingCount;

  bool get isFull => status == 'penuh';

  String get statusLabel => isFull ? 'Penuh' : 'Aktif';
}

/// Data yang dikirim saat membuat post baru (`POST /api/forum/posts/`).
class RidePostInput {
  const RidePostInput({
    required this.pickupPoint,
    required this.destination,
    required this.departureTime,
    required this.maxQuota,
    this.notes = '',
  });

  final String pickupPoint;
  final String destination;
  final DateTime departureTime;
  final int maxQuota;
  final String notes;

  Map<String, dynamic> toJson() => {
    'pickup_point': pickupPoint,
    'destination': destination,
    'departure_time': departureTime.toUtc().toIso8601String(),
    'max_quota': maxQuota,
    'notes': notes,
  };
}
