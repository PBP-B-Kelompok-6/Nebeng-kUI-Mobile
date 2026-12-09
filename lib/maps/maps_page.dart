import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/auth/widgets/auth_app_bar_action.dart';
import 'package:nebengkui_mobile/maps/models/titik_kumpul.dart';
import 'package:nebengkui_mobile/maps/screens/catatan_page.dart';
import 'package:nebengkui_mobile/maps/services/maps_api_client.dart';
import 'package:nebengkui_mobile/maps/utils/ensure_logged_in.dart';
import 'package:nebengkui_mobile/widgets/left_drawer.dart';

enum _Filter {
  semua('Semua'),
  fakultas('Fakultas'),
  stasiunGerbang('Stasiun & Gerbang'),
  favorit('Favorit');

  const _Filter(this.label);

  final String label;

  bool matches(TitikKumpul t) {
    switch (this) {
      case _Filter.semua:
        return true;
      case _Filter.fakultas:
        return t.kategori == 'fakultas' || t.kategori == 'perpustakaan';
      case _Filter.stasiunGerbang:
        return t.kategori == 'stasiun' || t.kategori == 'gerbang';
      case _Filter.favorit:
        return t.isStarred;
    }
  }
}

Color _kategoriColor(String kategori) {
  switch (kategori) {
    case 'halte':
      return Colors.teal;
    case 'gerbang':
      return Colors.indigo;
    case 'perpustakaan':
      return Colors.deepOrange;
    case 'stasiun':
      return Colors.cyan.shade700;
    case 'fakultas':
      return Colors.deepPurple;
    case 'ev':
      return Colors.amber.shade800;
    case 'sepeda':
      return Colors.green;
    case 'kos':
      return Colors.pink;
    default:
      return Colors.blueGrey;
  }
}

class MapsPage extends StatefulWidget {
  const MapsPage({
    super.key,
    this.titikJemput,
    this.destination,
    this.reservasiId,
  });

  final String? titikJemput;
  final String? destination;
  final int? reservasiId;

  @override
  State<MapsPage> createState() => _MapsPageState();
}

class _MapsPageState extends State<MapsPage> {
  static final LatLng _uiCenter = LatLng(-6.3628, 106.8272);

  final MapsApiClient _api = MapsApiClient.instance;
  final AuthService _auth = AuthService.instance;
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  late Future<List<TitikKumpul>> _future;
  LatLng? _lokasi;
  int? _selectedId;
  _Filter _filter = _Filter.semua;
  String _query = '';
  bool _starBusy = false;
  bool _locating = false;
  LatLng? _targetAwal;

  @override
  void initState() {
    super.initState();
    _future = _fetchAwal();
    // Login/logout mengubah status favorit (is_starred), jadi data diambil ulang.
    _auth.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    setState(() {
      if (!_auth.isLoggedIn && _filter == _Filter.favorit) {
        _filter = _Filter.semua;
      }
      _future = _fetch();
    });
  }

  Future<List<TitikKumpul>> _fetch() =>
      _api.fetchTitik(lat: _lokasi?.latitude, lon: _lokasi?.longitude);

  Future<List<TitikKumpul>> _fetchAwal() async {
    final data = await _fetch();
    final cocok = _cariTitik(data, widget.titikJemput);
    if (cocok != null) {
      _selectedId = cocok.id;
      _targetAwal = LatLng(cocok.lat, cocok.lon);
    }
    return data;
  }

  TitikKumpul? _cariTitik(List<TitikKumpul> data, String? teks) {
    final q = teks?.trim().toLowerCase() ?? '';
    if (q.isEmpty) return null;
    for (final t in data) {
      if (t.nama.toLowerCase() == q) return t;
    }
    for (final t in data) {
      final n = t.nama.toLowerCase();
      if (n.contains(q) || q.contains(n)) return t;
    }
    return null;
  }

  void _reload() {
    setState(() {
      _future = _fetch();
    });
  }

  Future<void> _refresh() async {
    final future = _fetch();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _messageOf(Object? error) =>
      error is MapsApiException ? error.message : 'Gagal memuat data: $error';

  List<TitikKumpul> _visible(List<TitikKumpul> all) {
    final q = _query.trim().toLowerCase();
    return all.where((t) {
      if (!_filter.matches(t)) return false;
      if (q.isNotEmpty && !t.nama.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  void _select(TitikKumpul t) {
    setState(() {
      _selectedId = t.id;
    });
    _mapController.move(LatLng(t.lat, t.lon), 17);
  }

  Future<void> _setFilter(_Filter filter) async {
    if (filter == _Filter.favorit && !await ensureLoggedIn(context)) return;
    if (!mounted) return;
    setState(() {
      _filter = filter;
    });
  }

  Future<void> _toggleStar(TitikKumpul t) async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;

    setState(() {
      _starBusy = true;
    });
    try {
      await _api.toggleStar(t.id);
      if (mounted) _reload();
    } on MapsApiException catch (error) {
      _snack(error.isUnauthorized ? 'Sesi berakhir. Silakan masuk lagi.' : error.message);
    } finally {
      if (mounted) {
        setState(() {
          _starBusy = false;
        });
      }
    }
  }

  Future<void> _openCatatan({TitikKumpul? titik}) async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => CatatanPage(titik: titik)),
    );
  }

  Future<void> _lokasiSaya() async {
    setState(() {
      _locating = true;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _snack('Layanan lokasi di perangkat mati.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _snack('Izin lokasi ditolak. Aktifkan lewat pengaturan perangkat.');
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        _lokasi = point;
        _future = _fetch(); // server mengurutkan dari yang terdekat
      });
      _mapController.move(point, 16);
    } catch (error) {
      _snack('Tidak bisa mengambil lokasi: $error');
    } finally {
      if (mounted) {
        setState(() {
          _locating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta & Titik Kumpul'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Catatan penjemputan',
            icon: const Icon(Icons.sticky_note_2_outlined),
            onPressed: _openCatatan,
          ),
          const AuthAppBarAction(),
        ],
      ),
      drawer: const LeftDrawer(),
      body: FutureBuilder<List<TitikKumpul>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError && !snapshot.hasData) {
            return _ErrorView(
              message: _messageOf(snapshot.error),
              onRetry: _reload,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.data!;
          final visible = _visible(all);
          final selected = _selectedId == null
              ? null
              : all.where((t) => t.id == _selectedId).firstOrNull;

          return Column(
            children: [
              if (snapshot.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator(minHeight: 2),
              _buildSearch(),
              _buildChips(),
              SizedBox(height: 280, child: _buildMap(visible, selected)),
              Expanded(child: _buildList(visible, selected)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            _query = value;
          });
        },
        decoration: InputDecoration(
          hintText: 'Cari halte atau titik kumpul...',
          prefixIcon: const Icon(Icons.search),
          isDense: true,
          border: const OutlineInputBorder(),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _query = '';
                    });
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final filter in _Filter.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(filter.label),
                selected: _filter == filter,
                onSelected: (_) => _setFilter(filter),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMap(List<TitikKumpul> visible, TitikKumpul? selected) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(initialCenter: _targetAwal ?? _uiCenter, initialZoom: _targetAwal != null ? 17 : 15),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'nebengkui_mobile',
            ),
            MarkerLayer(
              markers: [
                for (final t in visible)
                  Marker(
                    point: LatLng(t.lat, t.lon),
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: GestureDetector(
                      onTap: () => _select(t),
                      child: Icon(
                        Icons.location_on,
                        size: 40,
                        color: t.id == selected?.id
                            ? Colors.red
                            : _kategoriColor(t.kategori),
                      ),
                    ),
                  ),
                if (_lokasi != null)
                  Marker(
                    point: _lokasi!,
                    width: 22,
                    height: 22,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [TextSourceAttribution('OpenStreetMap contributors')],
            ),
          ],
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton.filled(
            tooltip: 'Lokasi saya',
            onPressed: _locating ? null : _lokasiSaya,
            icon: _locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ),
        if (selected != null)
          Positioned(
            left: 8,
            right: 8,
            bottom: 24,
            child: _SelectedCard(
              titik: selected,
              busy: _starBusy,
              onStar: () => _toggleStar(selected),
              onCatatan: () => _openCatatan(titik: selected),
              onClose: () {
                setState(() {
                  _selectedId = null;
                });
              },
            ),
          ),
      ],
    );
  }

  Widget _buildList(List<TitikKumpul> visible, TitikKumpul? selected) {
    if (visible.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(
                  _filter == _Filter.favorit
                      ? 'Belum ada titik favorit.'
                      : 'Tidak ada titik yang cocok.',
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final t = visible[index];
          return _TitikTile(
            titik: t,
            selected: t.id == selected?.id,
            busy: _starBusy,
            onTap: () => _select(t),
            onStar: () => _toggleStar(t),
          );
        },
      ),
    );
  }
}

class _TitikTile extends StatelessWidget {
  const _TitikTile({
    required this.titik,
    required this.selected,
    required this.busy,
    required this.onTap,
    required this.onStar,
  });

  final TitikKumpul titik;
  final bool selected;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onStar;

  @override
  Widget build(BuildContext context) {
    final color = _kategoriColor(titik.kategori);
    final subtitle = [
      titik.label,
      if (titik.jarakM != null) titik.jarakLabel,
    ].join(' · ');

    return Card(
      color: selected ? Colors.indigo.shade50 : null,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(Icons.place, color: color),
        ),
        title: Text(titik.nama, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle),
        trailing: IconButton(
          tooltip: titik.isStarred ? 'Hapus dari favorit' : 'Simpan ke favorit',
          onPressed: busy ? null : onStar,
          icon: Icon(
            titik.isStarred ? Icons.star : Icons.star_border,
            color: titik.isStarred ? Colors.amber.shade700 : null,
          ),
        ),
      ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({
    required this.titik,
    required this.busy,
    required this.onStar,
    required this.onCatatan,
    required this.onClose,
  });

  final TitikKumpul titik;
  final bool busy;
  final VoidCallback onStar;
  final VoidCallback onCatatan;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    titik.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    [
                      titik.label,
                      if (titik.jarakM != null) titik.jarakLabel,
                    ].join(' · '),
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (titik.deskripsi.isNotEmpty)
                    Text(
                      titik.deskripsi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: titik.isStarred ? 'Hapus dari favorit' : 'Simpan ke favorit',
              onPressed: busy ? null : onStar,
              icon: Icon(
                titik.isStarred ? Icons.star : Icons.star_border,
                color: titik.isStarred ? Colors.amber.shade700 : null,
              ),
            ),
            IconButton(
              tooltip: 'Catatan untuk titik ini',
              onPressed: onCatatan,
              icon: const Icon(Icons.sticky_note_2_outlined),
            ),
            IconButton(
              tooltip: 'Tutup',
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}