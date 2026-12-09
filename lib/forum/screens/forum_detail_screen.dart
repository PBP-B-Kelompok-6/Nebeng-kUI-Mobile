import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/forum/models/join_request.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';
import 'package:nebengkui_mobile/forum/services/forum_api.dart';

class ForumDetailScreen extends StatefulWidget {
  const ForumDetailScreen({required this.post, super.key});

  final RidePost post;

  @override
  State<ForumDetailScreen> createState() => _ForumDetailScreenState();
}

class _ForumDetailScreenState extends State<ForumDetailScreen> {
  final _api = ForumApi();

  late RidePost _post;
  List<JoinRequest> _requests = const [];
  bool _isDeleting = false;
  bool _isJoining = false;
  int? _decidingId;

  /// True jika ada perubahan (join/terima/hapus) yang perlu me-refresh feed.
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _refresh();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Ambil data terbaru post (kuota, status reservasiku) + daftar permintaan Join.
  Future<void> _refresh() async {
    try {
      final fresh = await _api.getPost(_post.id);
      List<JoinRequest> requests = const [];
      if (fresh.isMine && AuthService.instance.isLoggedIn) {
        requests = await _api.getJoinRequests(fresh.id);
      }
      if (!mounted) return;
      setState(() {
        _post = fresh;
        _requests = requests;
      });
    } on Exception {
      // Tetap tampilkan data dari feed bila refresh gagal.
    }
  }

  Future<void> _joinRide() async {
    if (!AuthService.instance.isLoggedIn) {
      _toast('Silakan login terlebih dahulu untuk nebeng.');
      return;
    }
    setState(() => _isJoining = true);
    try {
      await _api.joinPost(_post.id);
      _changed = true;
      _toast('Permintaan nebeng terkirim! Menunggu persetujuan.');
      await _refresh();
    } on Exception catch (error) {
      _toast(forumErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Future<void> _decide(JoinRequest request, {required bool accept}) async {
    setState(() => _decidingId = request.id);
    try {
      await _api.decideRequest(request.id, accept: accept);
      _changed = true;
      _toast(accept ? 'Permintaan diterima.' : 'Permintaan ditolak.');
      await _refresh();
    } on Exception catch (error) {
      _toast(forumErrorMessage(error));
    } finally {
      if (mounted) setState(() => _decidingId = null);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus post?'),
          content: const Text('Post tebengan ini akan dihapus permanen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    final navigator = Navigator.of(context);
    setState(() => _isDeleting = true);
    try {
      await _api.deletePost(_post.id);
      _toast('Post berhasil dihapus.');
      navigator.pop(true);
    } on Exception catch (error) {
      _toast(forumErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Detail Tebengan',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${post.pickupPoint} → ${post.destination}',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Chip(
                  label: Text(post.statusLabel),
                  backgroundColor: post.isFull
                      ? Colors.red.shade100
                      : Colors.green.shade100,
                ),
                if (post.hasPickupCoords && post.hasDestinationCoords) ...[
                  const SizedBox(height: 8),
                  _RouteMap(post: post),
                ],
                const Divider(height: 32),
                _InfoRow(label: 'Titik jemput', value: post.pickupPoint),
                _InfoRow(label: 'Tujuan', value: post.destination),
                _InfoRow(
                  label: 'Waktu berangkat',
                  value: formatForumDateTime(post.departureTime),
                ),
                _InfoRow(label: 'Pembuat', value: post.author),
                if (post.kendaraanName.isNotEmpty)
                  _InfoRow(label: 'Kendaraan', value: post.kendaraanName),
                _InfoRow(
                  label: 'Kursi',
                  value:
                      '${post.filledQuota} terisi dari ${post.maxQuota} '
                      '(tersisa ${post.seatsLeft})',
                ),
                _InfoRow(
                  label: 'Catatan',
                  value: post.notes.isEmpty ? '-' : post.notes,
                ),
                if (post.createdAt != null)
                  _InfoRow(
                    label: 'Dibuat',
                    value: formatForumDateTime(post.createdAt!),
                  ),
                if (post.myReservationStatus != null)
                  _InfoRow(
                    label: 'Reservasimu',
                    value: post.myReservationStatus!,
                  ),
                const SizedBox(height: 24),
                if (post.isMine) ..._ownerSection(context) else _joinButton(post),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _joinButton(RidePost post) {
    final hasJoined = post.myReservationStatus != null;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: (_isJoining || hasJoined || post.isFull) ? null : _joinRide,
        icon: _isJoining
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.directions_car),
        label: Text(
          hasJoined
              ? 'Sudah Diajukan (${post.myReservationStatus})'
              : post.isFull
                  ? 'Kuota Penuh'
                  : 'Nebeng Sekarang',
        ),
      ),
    );
  }

  List<Widget> _ownerSection(BuildContext context) {
    return [
      Text(
        'Permintaan Join',
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      if (_requests.isEmpty)
        const Text('Belum ada yang mengajukan Join.')
      else
        for (final r in _requests)
          Card(
            child: ListTile(
              title: Text(r.passenger),
              subtitle: Text('Status: ${r.status}'),
              trailing: r.isPending
                  ? (_decidingId == r.id
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Tolak',
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: _decidingId != null
                                  ? null
                                  : () => _decide(r, accept: false),
                            ),
                            IconButton(
                              tooltip: 'Terima',
                              icon: const Icon(Icons.check, color: Colors.green),
                              onPressed: _decidingId != null
                                  ? null
                                  : () => _decide(r, accept: true),
                            ),
                          ],
                        ))
                  : null,
            ),
          ),
      const SizedBox(height: 16),
      ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        onPressed: _isDeleting ? null : _delete,
        icon: const Icon(Icons.delete),
        label: Text(_isDeleting ? 'Menghapus...' : 'Hapus Post'),
      ),
    ];
  }
}

/// Peta kecil (tidak interaktif) berisi titik jemput (hijau) dan tujuan (merah).
class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.post});

  final RidePost post;

  @override
  Widget build(BuildContext context) {
    final pickup = LatLng(post.pickupLat!, post.pickupLon!);
    final destination = LatLng(post.destinationLat!, post.destinationLon!);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 200,
        child: FlutterMap(
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: [pickup, destination],
              padding: const EdgeInsets.all(40),
              maxZoom: 17,
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.nebengkui_mobile',
            ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [pickup, destination],
                  strokeWidth: 3,
                  color: Colors.blueGrey,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: pickup,
                  width: 36,
                  height: 36,
                  child: const Icon(Icons.trip_origin, color: Colors.green),
                ),
                Marker(
                  point: destination,
                  width: 36,
                  height: 36,
                  child: const Icon(Icons.location_on, color: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
