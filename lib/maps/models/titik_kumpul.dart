import 'package:nebengkui_mobile/maps/utils/json_utils.dart';

/// Titik kumpul sesuai response `GET /api/v1/maps/titik/`.
class TitikKumpul {
  const TitikKumpul({
    required this.id,
    required this.osmId,
    required this.nama,
    required this.kategori,
    required this.label,
    required this.lat,
    required this.lon,
    this.deskripsi = '',
    this.starCount = 0,
    this.isStarred = false,
    this.jarakM,
  });

  factory TitikKumpul.fromJson(Map<String, dynamic> json) {
    final kategori = asString(json['kategori']);
    return TitikKumpul(
      id: asInt(json['id']),
      osmId: asString(json['osm_id']),
      nama: asString(json['nama'], fallback: 'Tanpa nama'),
      kategori: kategori,
      label: asString(json['label'], fallback: kategori),
      lat: asDouble(json['lat']),
      lon: asDouble(json['lon']),
      deskripsi: asString(json['deskripsi']),
      starCount: asInt(json['star_count']),
      isStarred: json['is_starred'] == true,
      jarakM: asIntOrNull(json['jarak_m']),
    );
  }

  final int id;
  final String osmId;
  final String nama;

  /// Kode kategori dari server: halte, stasiun, gerbang, fakultas,
  /// perpustakaan, kos, ev, atau sepeda.
  final String kategori;

  /// Nama kategori yang siap ditampilkan, contoh "Halte Bikun".
  final String label;
  final double lat;
  final double lon;
  final String deskripsi;
  final int starCount;
  final bool isStarred;

  /// Jarak dari lokasi pengguna dalam meter. Null bila lokasi belum dikirim.
  final int? jarakM;

  String get jarakLabel {
    final meter = jarakM;
    if (meter == null) return '';
    return meter < 1000 ? '$meter m' : '${(meter / 1000).toStringAsFixed(1)} km';
  }
}