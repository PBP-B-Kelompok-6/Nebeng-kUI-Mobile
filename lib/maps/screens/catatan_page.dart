import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/maps/models/catatan_penjemputan.dart';
import 'package:nebengkui_mobile/maps/models/titik_kumpul.dart';
import 'package:nebengkui_mobile/maps/services/maps_api_client.dart';

/// Daftar catatan penjemputan milik pengguna: tambah, ubah, dan hapus.
///
/// Bila dibuka dari kartu sebuah titik, [titik] mengaitkan catatan baru ke
/// titik itu. Pengguna boleh melepasnya untuk membuat catatan umum.
class CatatanPage extends StatefulWidget {
  const CatatanPage({super.key, this.titik});

  final TitikKumpul? titik;

  @override
  State<CatatanPage> createState() => _CatatanPageState();
}

class _CatatanPageState extends State<CatatanPage> {
  final MapsApiClient _api = MapsApiClient.instance;
  final TextEditingController _controller = TextEditingController();

  late Future<List<CatatanPenjemputan>> _future;
  TitikKumpul? _titik;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titik = widget.titik;
    _future = _api.fetchCatatan();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = _api.fetchCatatan();
    });
  }

  Future<void> _refresh() async {
    final future = _api.fetchCatatan();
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

  /// Sesi habis: kembali ke peta (status login sudah direset oleh client).
  void _handleError(MapsApiException error) {
    if (error.isUnauthorized) {
      _snack('Sesi berakhir. Silakan masuk lagi.');
      if (mounted) Navigator.of(context).pop();
      return;
    }
    _snack(error.message);
  }

  Future<void> _tambah() async {
    final teks = _controller.text.trim();
    if (teks.isEmpty) {
      _snack('Catatan tidak boleh kosong.');
      return;
    }

    setState(() {
      _saving = true;
    });
    try {
      await _api.createCatatan(teks, titikId: _titik?.id);
      if (!mounted) return;
      _controller.clear();
      _reload();
    } on MapsApiException catch (error) {
      _handleError(error);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _edit(CatatanPenjemputan catatan) async {
    final teks = await showDialog<String>(
      context: context,
      builder: (context) => _EditCatatanDialog(initial: catatan.teks),
    );
    if (teks == null || teks == catatan.teks || !mounted) return;

    try {
      await _api.updateCatatan(catatan.id, teks);
      if (mounted) _reload();
    } on MapsApiException catch (error) {
      _handleError(error);
    }
  }

  Future<void> _hapus(CatatanPenjemputan catatan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('"${catatan.teks}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteCatatan(catatan.id);
      if (mounted) _reload();
    } on MapsApiException catch (error) {
      _handleError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Penjemputan'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildForm(),
          const Divider(height: 1),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final titik = _titik;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titik != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InputChip(
                avatar: const Icon(Icons.place, size: 18),
                label: Text('Untuk: ${titik.nama}'),
                onDeleted: () {
                  setState(() {
                    _titik = null;
                  });
                },
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: !_saving,
                  maxLength: 300,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (!_saving) _tambah();
                  },
                  decoration: const InputDecoration(
                    hintText: 'Tambah catatan baru',
                    border: OutlineInputBorder(),
                    isDense: true,
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _saving ? null : _tambah,
                style: FilledButton.styleFrom(backgroundColor: Colors.indigo),
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Tambah'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return FutureBuilder<List<CatatanPenjemputan>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError && !snapshot.hasData) {
          final error = snapshot.error;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is MapsApiException
                        ? error.message
                        : 'Gagal memuat catatan: $error',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = snapshot.data!;
        if (items.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Belum ada catatan.')),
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
            itemCount: items.length,
            itemBuilder: (context, index) {
              final catatan = items[index];
              return Card(
                child: ListTile(
                  title: Text(catatan.teks),
                  subtitle: catatan.titikNama.isEmpty
                      ? null
                      : Text(catatan.titikNama),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Ubah',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _edit(catatan),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _hapus(catatan),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Dialog ubah catatan. Controller dimiliki dialog sendiri supaya dibuang
/// dengan aman setelah animasi tutup selesai.
class _EditCatatanDialog extends StatefulWidget {
  const _EditCatatanDialog({required this.initial});

  final String initial;

  @override
  State<_EditCatatanDialog> createState() => _EditCatatanDialogState();
}

class _EditCatatanDialogState extends State<_EditCatatanDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah catatan'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 300,
        maxLines: null,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}