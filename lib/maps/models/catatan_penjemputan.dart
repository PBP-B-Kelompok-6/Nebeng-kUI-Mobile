import 'package:nebengkui_mobile/maps/utils/json_utils.dart';

/// Catatan penjemputan milik pengguna, sesuai `GET /api/v1/maps/catatan/`.
class CatatanPenjemputan {
  const CatatanPenjemputan({
    required this.id,
    required this.teks,
    this.titikId,
    this.titikNama = '',
    this.dibuat,
  });

  factory CatatanPenjemputan.fromJson(Map<String, dynamic> json) {
    return CatatanPenjemputan(
      id: asInt(json['id']),
      teks: asString(json['teks']),
      titikId: asIntOrNull(json['titik']),
      titikNama: asString(json['titik_nama']),
      dibuat: DateTime.tryParse(asString(json['dibuat'])),
    );
  }

  final int id;
  final String teks;

  /// ID titik kumpul yang dikaitkan, atau null untuk catatan umum.
  final int? titikId;
  final String titikNama;
  final DateTime? dibuat;
}