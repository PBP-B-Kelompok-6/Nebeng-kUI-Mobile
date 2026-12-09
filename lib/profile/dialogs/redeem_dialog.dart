import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/models/user_profile.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/services/profile_api_client.dart';
import 'package:nebengkui_mobile/profile/utils/formatters.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_dialog_frame.dart';

class RedeemDialog extends StatefulWidget {
  const RedeemDialog({
    super.key,
    required this.api,
    required this.profile,
  });

  final ProfileApiClient api;
  final UserProfile profile;

  @override
  State<RedeemDialog> createState() => _RedeemDialogState();
}

class _RedeemDialogState extends State<RedeemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _lots;
  int _lotsValue = 1;
  bool _isSaving = false;
  String? _error;

  int get _maxLots => widget.profile.exchangeLots;

  @override
  void initState() {
    super.initState();
    _lots = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _lots.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final result = await widget.api.redeemPoints(_lotsValue);
      if (!mounted) return;
      Navigator.of(context).pop(result);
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

  String? _validateLots(String? value) {
    final lots = int.tryParse(value?.trim() ?? '');
    if (lots == null || lots < 1) {
      return 'Minimal 1 paket.';
    }
    if (lots > _maxLots) {
      return 'Maksimal $_maxLots paket dengan poinmu sekarang.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final points = _lotsValue * widget.profile.pointsPerExchange;
    final rupiah = _lotsValue * widget.profile.rupiahPerExchange;

    return ProfileDialogFrame(
      title: 'Tukar Poin ke Saldo',
      subtitle: 'Poin akan dipotong dan saldo ditambahkan secara otomatis.',
      actions: [
        OutlinedButton(
          onPressed: _isSaving
              ? null
              : () => Navigator.of(context).pop(),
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
              : const Text('Tukar Sekarang'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null) ProfileFormError(message: _error!),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ProfileColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _summaryRow(
                    'Eco-Points tersedia',
                    '${widget.profile.rewardPoints} poin',
                  ),
                  const SizedBox(height: 10),
                  _summaryRow('Saldo sekarang', widget.profile.balanceDisplay),
                  const SizedBox(height: 10),
                  _summaryRow(
                    '1 paket',
                    '${widget.profile.pointsPerExchange} poin → '
                        '${formatRupiah(widget.profile.rupiahPerExchange)}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _lots,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: profileInputDecoration(
                'Jumlah paket',
                hint: 'Maksimal $_maxLots paket',
              ),
              validator: _validateLots,
              onChanged: (value) {
                final parsed = int.tryParse(value.trim()) ?? 1;
                setState(() {
                  _lotsValue = parsed < 1 ? 1 : parsed;
                });
              },
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: ProfileColors.surface,
                border: Border.all(color: ProfileColors.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$points poin → ${formatRupiah(rupiah)} ',
                style: const TextStyle(
                  color: ProfileColors.primary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: ProfileColors.textMuted,
              fontSize: 12.5,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          textAlign: TextAlign.right,
          style: const TextStyle(
            color: ProfileColors.text,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
