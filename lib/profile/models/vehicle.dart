/// Model kendaraan sesuai response `GET /api/v1/vehicles/`.
class Vehicle {
  const Vehicle({
    required this.id,
    required this.vehicleType,
    required this.vehicleTypeDisplay,
    required this.name,
    required this.plateNumber,
    required this.capacity,
    required this.capacityDisplay,
    required this.createdAt,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final type = _asString(json['vehicle_type'], fallback: 'motor');
    final capacity = _asInt(json['capacity'], fallback: 1);

    return Vehicle(
      id: _asInt(json['id']),
      vehicleType: type,
      vehicleTypeDisplay: _asString(
        json['vehicle_type_display'],
        fallback: _typeLabel(type),
      ),
      name: _asString(json['name']),
      plateNumber: _asString(json['plate_number']),
      capacity: capacity,
      capacityDisplay: _asString(
        json['capacity_display'],
        fallback: '$capacity kursi',
      ),
      createdAt: DateTime.tryParse(_asString(json['created_at'])),
    );
  }

  final int id;
  final String vehicleType;
  final String vehicleTypeDisplay;
  final String name;
  final String plateNumber;
  final int capacity;
  final String capacityDisplay;
  final DateTime? createdAt;

  bool get isCar => vehicleType == 'mobil';
  bool get isBicycle => vehicleType == 'sepeda';

  Map<String, dynamic> toPayload() => <String, dynamic>{
    'vehicle_type': vehicleType,
    'name': name,
    'plate_number': plateNumber,
    'capacity': capacity,
  };
}

String _typeLabel(String type) {
  switch (type) {
    case 'mobil':
      return 'Mobil';
    case 'sepeda':
      return 'Sepeda';
    case 'motor':
    default:
      return 'Motor';
  }
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _asString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final text = value.toString();
  return text.isEmpty ? fallback : text;
}
