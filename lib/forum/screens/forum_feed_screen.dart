import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';
import 'package:nebengkui_mobile/forum/screens/forum_detail_screen.dart';
import 'package:nebengkui_mobile/forum/screens/forum_form_screen.dart';
import 'package:nebengkui_mobile/forum/services/forum_api.dart';
import 'package:nebengkui_mobile/widgets/left_drawer.dart';

class ForumFeedScreen extends StatefulWidget {
  const ForumFeedScreen({super.key});

  @override
  State<ForumFeedScreen> createState() => _ForumFeedScreenState();
}

class _ForumFeedScreenState extends State<ForumFeedScreen> {
  final _api = ForumApi();
  late Future<List<RidePost>> _postsFuture;
  bool _mine = false;

  @override
  void initState() {
    super.initState();
    _postsFuture = _load();
  }

  Future<List<RidePost>> _load() {
    final isLoggedIn = AuthService.instance.isLoggedIn;
    return _api.getPosts(mine: _mine && isLoggedIn);
  }

  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _postsFuture = future;
    });
    try {
      await future;
    } on Exception {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _openForm() async {
    if (!AuthService.instance.isLoggedIn) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Silakan login terlebih dahulu untuk membuat post.'),
          ),
        );
      return;
    }
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ForumFormScreen()),
    );
    if (created == true && mounted) {
      await _reload();
    }
  }

  Future<void> _openDetail(RidePost post) async {
    // true bila post dihapus / ada Join atau keputusan baru di halaman detail.
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => ForumDetailScreen(post: post)),
    );
    if (changed == true && mounted) {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = AuthService.instance.isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Forum Tebengan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Buat Post'),
      ),
      body: Column(
        children: [
          if (isLoggedIn)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Semua')),
                  ButtonSegment(value: true, label: Text('Post saya')),
                ],
                selected: {_mine},
                onSelectionChanged: (selection) {
                  setState(() {
                    _mine = selection.first;
                    _postsFuture = _load();
                  });
                },
              ),
            ),
          Expanded(
            child: FutureBuilder<List<RidePost>>(
              future: _postsFuture,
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
                            'Gagal memuat forum: '
                            '${forumErrorMessage(snapshot.error!)}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _reload,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final posts = snapshot.data ?? const <RidePost>[];

                if (posts.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _reload,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 160),
                        child: Center(
                          child: Text(
                            _mine
                                ? 'Kamu belum membuat post.'
                                : 'Belum ada tebengan aktif.',
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      final post = posts[index];
                      return _PostCard(
                        post: post,
                        onTap: () => _openDetail(post),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post, required this.onTap});

  final RidePost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${post.pickupPoint} → ${post.destination}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(post.statusLabel),
                    backgroundColor: post.isFull
                        ? Colors.red.shade100
                        : Colors.green.shade100,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Berangkat: ${formatForumDateTime(post.departureTime)}'),
              Text('Oleh: ${post.author}${post.isMine ? ' (kamu)' : ''}'),
              Text('Kursi tersisa: ${post.seatsLeft} / ${post.maxQuota}'),
              if (post.kendaraanName.isNotEmpty) Text(post.kendaraanName),
              if (post.notes.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(post.notes, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              if (post.myReservationStatus != null ||
                  (post.isMine && post.pendingCount > 0)) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (post.myReservationStatus != null)
                      Chip(
                        label: Text('Reservasimu: ${post.myReservationStatus}'),
                      ),
                    if (post.isMine && post.pendingCount > 0)
                      Chip(
                        label: Text('${post.pendingCount} permintaan menunggu'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
