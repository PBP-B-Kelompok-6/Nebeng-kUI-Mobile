class PesanChat {
  const PesanChat({
    required this.id,
    required this.reservasi,
    required this.pengirim,
    required this.pengirimUsername,
    required this.teks,
    required this.timestamp,
  });

  factory PesanChat.fromJson(Map<String, dynamic> json) {
    return PesanChat(
      id: json['id'] as int,
      reservasi: json['reservasi'] as int,
      pengirim: json['pengirim'] as int,
      pengirimUsername: (json['pengirim_username'] as String?) ?? '',
      teks: (json['teks'] as String?) ?? '',
      timestamp: (json['timestamp'] as String?) ?? '',
    );
  }

  final int id;
  final int reservasi;
  final int pengirim;
  final String pengirimUsername;
  final String teks;
  final String timestamp;

  String get formattedTime {
    final parsed = DateTime.tryParse(timestamp);
    if (parsed == null) return '';
    final local = parsed.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
