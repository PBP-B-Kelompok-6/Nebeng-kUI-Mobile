/// Reservasi/permintaan Join pada sebuah post (`/api/reservasi/...`).
class JoinRequest {
  const JoinRequest({
    required this.id,
    required this.postId,
    required this.passenger,
    required this.status,
    this.pickup = '',
  });

  factory JoinRequest.fromJson(Map<String, dynamic> json) => JoinRequest(
    id: json['id'] as int,
    postId: json['tebengan'] as int? ?? 0,
    passenger: json['penumpang_username'] as String? ?? '',
    status: json['status'] as String? ?? 'MENUNGGU',
    pickup: json['titik_jemput'] as String? ?? '',
  );

  final int id;
  final int postId;
  final String passenger;
  final String status; // MENUNGGU | DITERIMA | DITOLAK | SELESAI
  final String pickup;

  bool get isPending => status == 'MENUNGGU';
}
