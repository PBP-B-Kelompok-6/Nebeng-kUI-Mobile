import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/reservasi/models/reservasi.dart';
import 'package:nebengkui_mobile/reservasi/screens/chat_detail_page.dart';
import 'package:nebengkui_mobile/reservasi/services/reservasi_service.dart';
import 'package:nebengkui_mobile/reservasi/widgets/reservasi_avatar.dart';
import 'package:nebengkui_mobile/widgets/left_drawer.dart';

class InboxReservasiPage extends StatefulWidget {
  const InboxReservasiPage({super.key});

  @override
  State<InboxReservasiPage> createState() => _InboxReservasiPageState();
}

class _InboxReservasiPageState extends State<InboxReservasiPage> {
  static const Color _primaryPurple = Color(0xFF5400E8);
  static const Color _mapTeal = Color(0xFF0D7A6B);

  final ReservasiService _service = ReservasiService();
  Future<List<Reservasi>>? _reservasiFuture;
  bool _includeAll = true;
  int? _processingId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    if (!ReservasiTeamPlaceholder.isAuthenticated) {
      _reservasiFuture = null;
      return;
    }
    _reservasiFuture = _service.getReservasiList(includeAll: _includeAll);
  }

  Future<void> _reload() async {
    if (!ReservasiTeamPlaceholder.isAuthenticated) return;
    final future = _service.getReservasiList(includeAll: _includeAll);
    setState(() {
      _reservasiFuture = future;
    });
    await future;
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'DITERIMA':
        return Colors.green;
      case 'MENUNGGU':
        return Colors.orange;
      case 'SELESAI':
        return Colors.blueGrey;
      case 'DITOLAK':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _handleDecide(Reservasi item, String action) async {
    if (_processingId != null) return;
    setState(() => _processingId = item.id);
    try {
      await _service.decideReservasi(reservasiId: item.id, action: action);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              action == 'accept'
                  ? 'Permintaan diterima. Chat sekarang terbuka.'
                  : 'Permintaan ditolak.',
            ),
          ),
        );
      await _reload();
    } on ReservasiApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.readableMessage)));
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  Future<void> _handleSelesaikan(Reservasi item) async {
    if (_processingId != null) return;
    setState(() => _processingId = item.id);
    try {
      await _service.selesaikanReservasi(reservasiId: item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Perjalanan selesai! Poin reward ditambahkan.'),
          ),
        );
      await _reload();
    } on ReservasiApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.readableMessage)));
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ReservasiTeamPlaceholder.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Reservasi & Obrolan'),
          backgroundColor: _primaryPurple,
          foregroundColor: Colors.white,
        ),
        drawer: const LeftDrawer(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 64, color: _primaryPurple),
                const SizedBox(height: 16),
                const Text(
                  'Sesi login belum tersedia.\n'
                  'Silakan login melalui modul Users untuk memuat daftar reservasi.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryPurple,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    await ReservasiTeamPlaceholder.openLoginScreen(context);
                    if (mounted) setState(_loadData);
                  },
                  icon: const Icon(Icons.login),
                  label: const Text('Ke Halaman Login (Modul Users)'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentUsername = ReservasiTeamPlaceholder.currentUsername;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservasi & Obrolan'),
        backgroundColor: _primaryPurple,
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 28),
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _includeAll = !_includeAll;
                  _loadData();
                });
              },
              icon: Icon(
                _includeAll ? Icons.filter_list_off : Icons.filter_list,
                color: Colors.white,
              ),
              label: Text(
                _includeAll ? 'Semua' : 'Aktif',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
      drawer: const LeftDrawer(),
      body: FutureBuilder<List<Reservasi>>(
        future: _reservasiFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat reservasi: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final items = snapshot.data ?? const <Reservasi>[];

          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reload,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: const Center(
                    child: Text('Belum ada riwayat reservasi.'),
                  ),
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isDriver = item.isDriver(currentUsername);
                final partnerRawUsername = item.partnerUsername(
                  currentUsername,
                );
                final partnerTitle = item.partnerTitle(currentUsername);
                final partnerAvatarUrl =
                    ReservasiTeamPlaceholder.resolveProfilePhotoUrl(
                      partnerRawUsername,
                      apiPhotoUrl: item.partnerFotoUrl(currentUsername),
                    );
                final isBusy = _processingId == item.id;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ReservasiAvatar(
                              username: partnerRawUsername,
                              imageUrl: partnerAvatarUrl,
                              radius: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                partnerTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Chip(
                              label: Text(
                                item.status,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              backgroundColor: _statusColor(item.status),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text('Rute: ${item.ruteLabel}'),
                        Text('Titik Jemput: ${item.effectiveTitikJemput}'),
                        Text('Waktu: ${item.formattedWaktuJemput}'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (isDriver && item.status == 'MENUNGGU') ...[
                              OutlinedButton.icon(
                                onPressed: isBusy
                                    ? null
                                    : () => _handleDecide(item, 'reject'),
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                                label: const Text(
                                  'Tolak',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: isBusy
                                    ? null
                                    : () => _handleDecide(item, 'accept'),
                                icon: const Icon(Icons.check),
                                label: const Text('Terima'),
                              ),
                            ],
                            if (isDriver && item.status == 'DITERIMA')
                              OutlinedButton.icon(
                                onPressed: isBusy
                                    ? null
                                    : () => _handleSelesaikan(item),
                                icon: const Icon(Icons.flag_outlined),
                                label: const Text('Selesaikan'),
                              ),
                            ElevatedButton.icon(
                              onPressed: item.chatUnlocked
                                  ? () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => ChatDetailPage(
                                            reservasiId: item.id,
                                            partnerName: partnerTitle,
                                            partnerUsername: partnerRawUsername,
                                            partnerAvatarUrl: partnerAvatarUrl,
                                            titikJemput:
                                                item.effectiveTitikJemput,
                                            destination: item.destination,
                                            formattedWaktuJemput:
                                                item.formattedWaktuJemput,
                                            isReadOnly:
                                                item.status == 'SELESAI',
                                          ),
                                        ),
                                      );
                                      if (mounted) await _reload();
                                    }
                                  : null,
                              icon: Icon(
                                item.chatUnlocked ? Icons.chat : Icons.lock,
                              ),
                              label: Text(
                                item.chatUnlocked
                                    ? 'Buka Obrolan'
                                    : 'Chat Terkunci',
                              ),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _mapTeal,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  ReservasiTeamPlaceholder.openMapScreen(
                                    context,
                                    titikJemput: item.effectiveTitikJemput,
                                    destination: item.destination,
                                    reservasiId: item.id,
                                  ),
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('Buka Peta'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
