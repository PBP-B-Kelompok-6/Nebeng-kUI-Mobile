import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:nebengkui_mobile/forum/models/pickup_point.dart';

/// Memilih satu titik kumpul dari peta (OpenStreetMap) atau dari daftar.
/// Mengembalikan [PickupPoint] lewat `Navigator.pop`.
class PointPickerScreen extends StatefulWidget {
  const PointPickerScreen({
    required this.title,
    required this.points,
    this.selected,
    this.excludeId,
    super.key,
  });

  final String title;
  final List<PickupPoint> points;
  final PickupPoint? selected;

  /// Titik yang tidak boleh dipilih (mis. titik jemput saat memilih tujuan).
  final int? excludeId;

  @override
  State<PointPickerScreen> createState() => _PointPickerScreenState();
}

class _PointPickerScreenState extends State<PointPickerScreen> {
  // Pusat kampus UI Depok, dipakai bila belum ada titik terpilih.
  static const _defaultCenter = LatLng(-6.3607, 106.8272);

  final _mapController = MapController();
  PickupPoint? _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
  }

  List<PickupPoint> get _filtered {
    final q = _query.trim().toLowerCase();
    return widget.points
        .where((p) => p.id != widget.excludeId)
        .where((p) => q.isEmpty || p.nama.toLowerCase().contains(q))
        .toList();
  }

  void _select(PickupPoint point) {
    setState(() => _selected = point);
    _mapController.move(LatLng(point.lat, point.lon), 16);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _filtered;
    final center = _selected != null
        ? LatLng(_selected!.lat, _selected!.lon)
        : _defaultCenter;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: scheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 260,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(initialCenter: center, initialZoom: 15),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.nebengkui_mobile',
                ),
                MarkerLayer(
                  markers: [
                    for (final p in items)
                      Marker(
                        point: LatLng(p.lat, p.lon),
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          onTap: () => _select(p),
                          child: Icon(
                            Icons.location_on,
                            size: p.id == _selected?.id ? 40 : 28,
                            color: p.id == _selected?.id
                                ? Colors.red
                                : scheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari titik kumpul',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('Titik tidak ditemukan.'))
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final p = items[index];
                      return ListTile(
                        selected: p.id == _selected?.id,
                        leading: const Icon(Icons.place_outlined),
                        title: Text(p.nama),
                        subtitle: Text(p.label),
                        onTap: () => _select(p),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _selected == null
                      ? null
                      : () => Navigator.pop(context, _selected),
                  child: Text(
                    _selected == null
                        ? 'Pilih titik dulu'
                        : 'Pilih ${_selected!.nama}',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
