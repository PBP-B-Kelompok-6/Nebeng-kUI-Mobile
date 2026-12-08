import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/reservasi/models/pesan_chat.dart';
import 'package:nebengkui_mobile/reservasi/services/reservasi_service.dart';
import 'package:nebengkui_mobile/reservasi/widgets/reservasi_avatar.dart';

class ChatDetailPage extends StatefulWidget {
  const ChatDetailPage({
    super.key,
    required this.reservasiId,
    required this.partnerName,
    this.partnerUsername,
    this.partnerAvatarUrl,
    this.titikJemput = '-',
    this.destination = '',
    this.formattedWaktuJemput = '',
    this.isReadOnly = false,
  });

  final int reservasiId;
  final String partnerName;
  final String? partnerUsername;
  final String? partnerAvatarUrl;
  final String titikJemput;
  final String destination;
  final String formattedWaktuJemput;
  final bool isReadOnly;

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  static const Color _primaryPurple = Color(0xFF5400E8);
  static const Color _mapTeal = Color(0xFF0D7A6B);

  final ReservasiService _service = ReservasiService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<PesanChat> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _fetchMessages() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _service.getChatMessages(
        reservasiId: widget.reservasiId,
      );
      if (!mounted) return;
      setState(() {
        _messages = data;
        _loading = false;
      });
      _scrollToBottom();
    } on ReservasiApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.readableMessage;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Kesalahan jaringan: $e';
        _loading = false;
      });
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      final created = await _service.sendChatMessage(
        reservasiId: widget.reservasiId,
        teks: text,
      );
      if (!mounted) return;
      _messageController.clear();
      setState(() {
        _messages = [..._messages, created];
      });
      _scrollToBottom();
    } on ReservasiApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.readableMessage)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showLastMessageActions(PesanChat pesan) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Pesan Terakhir'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text(
                'Tarik / Hapus Pesan',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == 'edit') {
      await _editLastMessage(pesan);
    } else if (choice == 'delete') {
      await _deleteLastMessage(pesan);
    }
  }

  Future<void> _editLastMessage(PesanChat pesan) async {
    final updatedText = await showDialog<String>(
      context: context,
      builder: (context) => _EditMessageDialog(initialText: pesan.teks),
    );

    if (!mounted || updatedText == null || updatedText.isEmpty) return;

    try {
      final edited = await _service.editChatMessage(
        pesanId: pesan.id,
        teks: updatedText,
      );
      if (!mounted) return;
      setState(() {
        _messages = [
          for (final item in _messages) item.id == pesan.id ? edited : item,
        ];
      });
    } on ReservasiApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.readableMessage)));
    }
  }

  Future<void> _deleteLastMessage(PesanChat pesan) async {
    try {
      await _service.deleteChatMessage(pesanId: pesan.id);
      if (!mounted) return;
      setState(() {
        _messages = _messages.where((item) => item.id != pesan.id).toList();
      });
    } on ReservasiApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.readableMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUsername = ReservasiTeamPlaceholder.currentUsername;
    final avatarUsername = widget.partnerUsername ?? widget.partnerName;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _primaryPurple,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            ReservasiAvatar(
              username: avatarUsername,
              imageUrl: widget.partnerAvatarUrl,
              radius: 17,
              backgroundColor: Colors.white24,
              foregroundColor: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(widget.partnerName, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Muat ulang pesan',
              onPressed: _fetchMessages,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTripSummaryBanner(context),
          Expanded(child: _buildBody(currentUsername)),
          if (widget.isReadOnly)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.grey.shade200,
              child: const Text(
                'Perjalanan telah selesai. Obrolan bersifat arsip.',
                textAlign: TextAlign.center,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send, color: _primaryPurple),
                    onPressed: _sending ? null : _sendMessage,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTripSummaryBanner(BuildContext context) {
    final subtitleParts = <String>[
      widget.titikJemput,
      if (widget.formattedWaktuJemput.isNotEmpty) widget.formattedWaktuJemput,
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3EEFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0D4FC)),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_car, color: _primaryPurple),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Titik Jemput & Waktu',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' • '),
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _mapTeal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: () => ReservasiTeamPlaceholder.openMapScreen(
              context,
              titikJemput: widget.titikJemput,
              destination: widget.destination,
              reservasiId: widget.reservasiId,
            ),
            icon: const Icon(Icons.map_outlined, size: 16),
            label: const Text('Buka Peta', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(String? currentUsername) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _fetchMessages,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return const Center(
        child: Text('Belum ada pesan. Mulai obrolan sekarang!'),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMessages,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16.0),
        itemCount: _messages.length,
        itemBuilder: (context, index) {
          final pesan = _messages[index];
          final isMe = pesan.pengirimUsername == currentUsername;
          final isLastEditable =
              !widget.isReadOnly && isMe && index == _messages.length - 1;

          return Align(
            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
            child: GestureDetector(
              onLongPress: isLastEditable
                  ? () => _showLastMessageActions(pesan)
                  : null,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                ),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isMe ? _primaryPurple : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: isMe
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      pesan.teks,
                      style: TextStyle(
                        color: isMe ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isLastEditable
                          ? '${pesan.formattedTime} • Tekan tahan untuk edit/hapus'
                          : pesan.formattedTime,
                      style: TextStyle(
                        fontSize: 10,
                        color: isMe ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EditMessageDialog extends StatefulWidget {
  const _EditMessageDialog({required this.initialText});

  final String initialText;

  @override
  State<_EditMessageDialog> createState() => _EditMessageDialogState();
}

class _EditMessageDialogState extends State<_EditMessageDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Pesan'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
