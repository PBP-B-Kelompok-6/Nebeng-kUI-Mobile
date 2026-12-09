import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';
import 'package:nebengkui_mobile/forum/services/forum_api.dart';
import 'package:nebengkui_mobile/services/api_client.dart';
import 'package:nebengkui_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

class ForumFormScreen extends StatefulWidget {
  const ForumFormScreen({super.key});

  @override
  State<ForumFormScreen> createState() => _ForumFormScreenState();
}

class _ForumFormScreenState extends State<ForumFormScreen> {
  final _api = ForumApi();
  final _formKey = GlobalKey<FormState>();
  final _departureController = TextEditingController();

  String _pickupPoint = '';
  String _destination = '';
  String _maxQuota = '1';
  String _notes = '';
  DateTime? _departure;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _departureController.dispose();
    super.dispose();
  }

  Future<void> _pickDeparture() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _departure ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _departure ?? now.add(const Duration(hours: 1)),
      ),
    );
    if (time == null || !mounted) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      _departure = picked;
      _departureController.text = formatForumDateTime(picked);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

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
      _isSubmitting = true;
    });

    try {
      await _api.createPost(
        RidePostInput(
          pickupPoint: _pickupPoint.trim(),
          destination: _destination.trim(),
          departureTime: _departure!,
          maxQuota: int.parse(_maxQuota.trim()),
          notes: _notes.trim(),
        ),
        token: token,
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Post berhasil dibuat!')));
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
          _isSubmitting = false;
        });
      }
    }
  }

  InputDecoration _decoration(String label, {String? hint, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buat Post Tebengan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  decoration: _decoration(
                    'Titik jemput',
                    hint: 'Contoh: Gerbang Kutek',
                  ),
                  onChanged: (value) => _pickupPoint = value,
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Titik jemput tidak boleh kosong!';
                    if (text.length > 200) {
                      return 'Titik jemput maksimal 200 karakter!';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  decoration: _decoration(
                    'Tujuan',
                    hint: 'Contoh: Fakultas Teknik',
                  ),
                  onChanged: (value) => _destination = value,
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Tujuan tidak boleh kosong!';
                    if (text.length > 200) {
                      return 'Tujuan maksimal 200 karakter!';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  controller: _departureController,
                  readOnly: true,
                  decoration: _decoration(
                    'Waktu berangkat',
                    hint: 'Pilih tanggal dan jam',
                    suffix: const Icon(Icons.calendar_today),
                  ),
                  onTap: _pickDeparture,
                  validator: (value) {
                    final departure = _departure;
                    if (departure == null) {
                      return 'Waktu berangkat wajib diisi!';
                    }
                    if (!departure.isAfter(DateTime.now())) {
                      return 'Waktu berangkat harus di masa depan!';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  initialValue: _maxQuota,
                  keyboardType: TextInputType.number,
                  decoration: _decoration(
                    'Jumlah kursi tersedia (1-6)',
                    hint: 'Contoh: 2',
                  ),
                  onChanged: (value) => _maxQuota = value,
                  validator: (value) {
                    final quota = int.tryParse(value?.trim() ?? '');
                    if (quota == null) return 'Masukkan angka yang valid!';
                    if (quota < 1 || quota > 6) {
                      return 'Kuota harus antara 1 sampai 6!';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextFormField(
                  maxLines: 3,
                  decoration: _decoration(
                    'Catatan (opsional)',
                    hint: 'Motor/mobil, patokan, dll.',
                  ),
                  onChanged: (value) => _notes = value,
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
