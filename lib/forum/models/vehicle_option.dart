/// Kendaraan milik user (`GET /api/v1/vehicles/`) untuk memilih kendaraan di form.
class VehicleOption {
  const VehicleOption({
    required this.id,
    required this.name,
    required this.plateNumber,
    required this.capacity,
    this.typeLabel = '',
  });

  factory VehicleOption.fromJson(Map<String, dynamic> json) => VehicleOption(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    plateNumber: json['plate_number'] as String? ?? '',
    capacity: json['capacity'] as int? ?? 1,
    typeLabel: json['vehicle_type_display'] as String? ?? '',
  );

  final int id;
  final String name;
  final String plateNumber;
  final int capacity;
  final String typeLabel;

  /// Kursi untuk penumpang = kapasitas dikurangi pengemudi, minimal 1.
  /// Harus sama dengan aturan server (`max(capacity - 1, 1)`).
  int get passengerSeats => capacity - 1 < 1 ? 1 : capacity - 1;

  String get label => '$name ($plateNumber)';
}
