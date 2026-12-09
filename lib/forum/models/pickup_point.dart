/// Titik kumpul dari peta (`GET /api/v1/maps/titik/`).
class PickupPoint {
  const PickupPoint({
    required this.id,
    required this.nama,
    required this.label,
    required this.lat,
    required this.lon,
    this.deskripsi = '',
  });

  factory PickupPoint.fromJson(Map<String, dynamic> json) => PickupPoint(
    id: json['id'] as int,
    nama: json['nama'] as String? ?? '',
    label: json['label'] as String? ?? '',
    lat: (json['lat'] as num).toDouble(),
    lon: (json['lon'] as num).toDouble(),
    deskripsi: json['deskripsi'] as String? ?? '',
  );

  final int id;
  final String nama;
  final String label; // mis. "Halte Bikun"
  final double lat;
  final double lon;
  final String deskripsi;
}
