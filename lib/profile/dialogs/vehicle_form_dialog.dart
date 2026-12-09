import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/models/vehicle.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/services/profile_api_client.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_dialog_frame.dart';

class VehicleFormDialog extends StatefulWidget {
  const VehicleFormDialog({super.key, required this.api, this.vehicle});

  final ProfileApiClient api;
  final Vehicle? vehicle;

  bool get isEditing => vehicle != null;

  @override
  State<VehicleFormDialog> createState() => _VehicleFormDialogState();
}

class _VehicleFormDialogState extends State<VehicleFormDialog> {
  static const Map<String, String> _vehicleTypes = <String, String>{
    'motor': 'Motor',
    'mobil': 'Mobil',
    'sepeda': 'Sepeda',
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _plate;
  late String _type;
  late int _capacity;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.vehicle;
    _name = TextEditingController(text: vehicle?.name ?? '');
    _plate = TextEditingController(text: vehicle?.plateNumber ?? '');
    _type = vehicle?.vehicleType ?? 'motor';
    _capacity = (vehicle?.capacity ?? 1).clamp(1, 8).toInt();
  }

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final payload = <String, dynamic>{
      'vehicle_type': _type,
      'name': _name.text.trim(),
      'plate_number': _plate.text.trim().toUpperCase(),
      'capacity': _capacity,
    };

    try {
      final saved = widget.isEditing
          ? await widget.api.updateVehicle(widget.vehicle!.id, payload)
          : await widget.api.createVehicle(payload);
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on ProfileApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.isUnauthorized
            ? 'Sesi kamu sudah berakhir. Tutup dialog lalu masuk kembali.'
            : error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Terjadi kesalahan tak terduga: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String? _validatePlate(String? value) {
    final plate = (value ?? '').trim().toUpperCase();
    if (plate.isEmpty) return 'Pelat nomor tidak boleh kosong.';
    if (!RegExp(r'^[A-Z]{1,2}\s?\d{1,4}(\s?[A-Z]{1,3})?$').hasMatch(plate)) {
      return 'Format pelat tidak valid. Contoh: B 4567 XYZ';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ProfileDialogFrame(
      title: widget.isEditing ? 'Edit Kendaraan' : 'Tambah Kendaraan',
      subtitle: widget.isEditing
          ? 'Perbarui data kendaraan yang sudah terdaftar.'
          : 'Daftarkan kendaraanmu untuk mulai memberi tebengan.',
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          style: profileSecondaryButtonStyle(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          style: profilePrimaryButtonStyle(),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(widget.isEditing ? 'Simpan' : 'Tambah'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null) ProfileFormError(message: _error!),
            DropdownButtonFormField<String>(
              initialValue: _type,
              isExpanded: true,
              decoration: profileInputDecoration('Jenis kendaraan'),
              items: [
                for (final entry in _vehicleTypes.entries)
                  DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
              ],
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _type = value ?? 'motor'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: profileInputDecoration(
                'Merek & model',
                hint: 'Contoh: Honda Vario 125',
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Nama kendaraan tidak boleh kosong.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _plate,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 ]')),
              ],
              decoration: profileInputDecoration(
                'Pelat nomor',
                hint: 'Contoh: B 4567 XYZ',
              ),
              validator: _validatePlate,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _capacity,
              isExpanded: true,
              decoration: profileInputDecoration('Kapasitas kursi'),
              items: [
                for (var value = 1; value <= 8; value++)
                  DropdownMenuItem<int>(
                    value: value,
                    child: Text('$value kursi'),
                  ),
              ],
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _capacity = value ?? 1),
            ),
            const SizedBox(height: 8),
            const Text(
              'Kapasitas adalah jumlah kursi kosong yang bisa ditawarkan.',
              style: TextStyle(color: ProfileColors.textSoft, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
