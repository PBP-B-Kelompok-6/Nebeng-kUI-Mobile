import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';
import 'package:nebengkui_mobile/forum/services/forum_api.dart';
import 'package:nebengkui_mobile/services/api_client.dart';
import 'package:nebengkui_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

class ForumDetailScreen extends StatefulWidget {
  const ForumDetailScreen({required this.post, super.key});

  final RidePost post;

  @override
  State<ForumDetailScreen> createState() => _ForumDetailScreenState();
}

class _ForumDetailScreenState extends State<ForumDetailScreen> {
  final _api = ForumApi();
  bool _isDeleting = false;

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

    final auth = context.read<AuthState>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final token = auth.token;
    if (token == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await _api.deletePost(widget.post.id, token: token);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Post berhasil dihapus.')));
      navigator.pop(true);
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        // Token tidak valid/kedaluwarsa: hapus sesi lokal.
        await auth.logout();
      }
      messenger.showSnackBar(SnackBar(content: Text(forumErrorMessage(error))));
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(forumErrorMessage(error))));
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Detail Tebengan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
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
            const Divider(height: 32),
            _InfoRow(label: 'Titik jemput', value: post.pickupPoint),
            _InfoRow(label: 'Tujuan', value: post.destination),
            _InfoRow(
              label: 'Waktu berangkat',
              value: formatForumDateTime(post.departureTime),
            ),
            _InfoRow(label: 'Pembuat', value: post.author),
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
              _InfoRow(label: 'Reservasimu', value: post.myReservationStatus!),
            if (post.isMine) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: _isDeleting ? null : _delete,
                icon: const Icon(Icons.delete),
                label: Text(_isDeleting ? 'Menghapus...' : 'Hapus Post'),
              ),
            ],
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
