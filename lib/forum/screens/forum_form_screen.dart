import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/auth/services/auth_service.dart';
import 'package:nebengkui_mobile/forum/models/pickup_point.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';
import 'package:nebengkui_mobile/forum/models/vehicle_option.dart';
import 'package:nebengkui_mobile/forum/screens/point_picker_screen.dart';
import 'package:nebengkui_mobile/forum/services/forum_api.dart';

class ForumFormScreen extends StatefulWidget {
  const ForumFormScreen({super.key});

  @override
  State<ForumFormScreen> createState() => _ForumFormScreenState();
}

class _ForumFormScreenState extends State<ForumFormScreen> {
  final _api = ForumApi();
  final _formKey = GlobalKey<FormState>();
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _departureController = TextEditingController();

  late Future<void> _initialLoad;
  List<VehicleOption> _vehicles = const [];
  List<PickupPoint> _points = const [];

  VehicleOption? _vehicle;
  PickupPoint? _pickup;
  PickupPoint? _destination;
  DateTime? _departure;
  String _notes = '';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _initialLoad = _loadOptions();
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _departureController.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final results = await Future.wait([
      _api.getMyVehicles(),
      _api.getPickupPoints(),
    ]);
    _vehicles = results[0] as List<VehicleOption>;
    _points = results[1] as List<PickupPoint>;
    if (_vehicles.length == 1) _vehicle = _vehicles.first;
  }

  void _retry() {
    setState(() {
      _initialLoad = _loadOptions();
    });
  }

  Future<void> _pickPoint({required bool isPickup}) async {
    final picked = await Navigator.push<PickupPoint>(
      context,
      MaterialPageRoute(
        builder: (_) => PointPickerScreen(
          title: isPickup ? 'Pilih titik jemput' : 'Pilih titik tujuan',
          points: _points,
          selected: isPickup ? _pickup : _destination,
          excludeId: isPickup ? _destination?.id : _pickup?.id,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isPickup) {
        _pickup = picked;
        _pickupController.text = picked.nama;
      } else {
        _destination = picked;
        _destinationController.text = picked.nama;
      }
    });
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

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (!AuthService.instance.isLoggedIn) {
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
          kendaraanId: _vehicle!.id,
          pickupNodeId: _pickup!.id,
          destinationNodeId: _destination!.id,
          departureTime: _departure!,
          notes: _notes.trim(),
        ),
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Post berhasil dibuat!')));
      navigator.pop(true);
    } on ApiException catch (error) {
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

  Widget _padded(Widget child) =>
      Padding(padding: const EdgeInsets.all(8), child: child);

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
      body: FutureBuilder<void>(
        future: _initialLoad,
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
                      'Gagal memuat data: ${forumErrorMessage(snapshot.error!)}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (_vehicles.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Kamu harus mendaftarkan kendaraan di halaman Profil '
                  'sebelum bisa menawarkan tumpangan.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return _buildForm(context);
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _padded(
              DropdownButtonFormField<VehicleOption>(
                initialValue: _vehicle,
                isExpanded: true,
                decoration: _decoration('Kendaraan'),
                items: [
                  for (final v in _vehicles)
                    DropdownMenuItem(
                      value: v,
                      child: Text(
                        '${v.label} • ${v.typeLabel}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _vehicle = value),
                validator: (value) =>
                    value == null ? 'Pilih kendaraan terlebih dahulu!' : null,
              ),
            ),
            if (_vehicle != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Kuota otomatis: ${_vehicle!.passengerSeats} kursi penumpang '
                  '(kapasitas ${_vehicle!.capacity} dikurangi pengemudi).',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            _padded(
              TextFormField(
                controller: _pickupController,
                readOnly: true,
                decoration: _decoration(
                  'Titik jemput',
                  hint: 'Pilih dari peta',
                  suffix: const Icon(Icons.map_outlined),
                ),
                onTap: () => _pickPoint(isPickup: true),
                validator: (_) =>
                    _pickup == null ? 'Titik jemput wajib dipilih!' : null,
              ),
            ),
            _padded(
              TextFormField(
                controller: _destinationController,
                readOnly: true,
                decoration: _decoration(
                  'Titik tujuan',
                  hint: 'Pilih dari peta',
                  suffix: const Icon(Icons.map_outlined),
                ),
                onTap: () => _pickPoint(isPickup: false),
                validator: (_) {
                  if (_destination == null) return 'Titik tujuan wajib dipilih!';
                  if (_destination!.id == _pickup?.id) {
                    return 'Tujuan tidak boleh sama dengan titik jemput!';
                  }
                  return null;
                },
              ),
            ),
            _padded(
              TextFormField(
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
                  if (departure == null) return 'Waktu berangkat wajib diisi!';
                  if (!departure.isAfter(DateTime.now())) {
                    return 'Waktu berangkat harus di masa depan!';
                  }
                  return null;
                },
              ),
            ),
            _padded(
              TextFormField(
                maxLines: 3,
                decoration: _decoration(
                  'Catatan (opsional)',
                  hint: 'Patokan, helm tersedia, dll.',
                ),
                onChanged: (value) => _notes = value,
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: _padded(
                ElevatedButton(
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
    );
  }
}
