import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/models/user_profile.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/services/profile_api_client.dart';
import 'package:nebengkui_mobile/profile/utils/faculties.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_dialog_frame.dart';

class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({
    super.key,
    required this.api,
    required this.profile,
  });

  final ProfileApiClient api;
  final UserProfile profile;

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _npm;
  late final TextEditingController _phone;
  late final TextEditingController _bio;
  late final TextEditingController _photoUrl;
  late String _faculty;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _firstName = TextEditingController(text: widget.profile.firstName);
    _lastName = TextEditingController(text: widget.profile.lastName);
    _npm = TextEditingController(text: widget.profile.npm);
    _phone = TextEditingController(text: widget.profile.phoneNumber);
    _bio = TextEditingController(text: widget.profile.bio);
    _photoUrl = TextEditingController(text: widget.profile.profilePicture);
    _faculty = widget.profile.faculty;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _npm.dispose();
    _phone.dispose();
    _bio.dispose();
    _photoUrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final updated = await widget.api.updateProfile(<String, dynamic>{
        'first_name': _firstName.text.trim(),
        'last_name': _lastName.text.trim(),
        'npm': _npm.text.trim(),
        'phone_number': _phone.text.trim(),
        'faculty': _faculty,
        'bio': _bio.text.trim(),
        'profile_picture': _photoUrl.text.trim(),
      });
      if (!mounted) return;
      Navigator.of(context).pop(updated);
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

  String? _validateNpm(String? value) {
    final npm = value?.trim() ?? '';
    if (npm.isEmpty) return null;
    if (npm.length != 10 || int.tryParse(npm) == null) {
      return 'NPM harus 10 digit angka.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return null;
    if (phone.length < 9 || phone.length > 16) {
      return 'Nomor HP harus 9–16 digit.';
    }
    return null;
  }

  String? _validatePhotoUrl(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'URL foto harus diawali http:// atau https://';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final facultyOptions = <String>[
      '',
      ...faculties,
      if (_faculty.isNotEmpty && !faculties.contains(_faculty)) _faculty,
    ];

    return ProfileDialogFrame(
      title: 'Edit Profil',
      subtitle: 'Perbarui data diri yang tampil di halaman profil.',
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
              : const Text('Simpan'),
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null) ProfileFormError(message: _error!),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 420) {
                  return Column(
                    children: [
                      _field(
                        controller: _firstName,
                        label: 'Nama depan',
                        validator: (value) =>
                            (value ?? '').trim().isEmpty
                            ? 'Nama depan tidak boleh kosong.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _field(
                        controller: _lastName,
                        label: 'Nama belakang',
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _field(
                        controller: _firstName,
                        label: 'Nama depan',
                        validator: (value) =>
                            (value ?? '').trim().isEmpty
                            ? 'Nama depan tidak boleh kosong.'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        controller: _lastName,
                        label: 'Nama belakang',
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _npm,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: profileInputDecoration('NPM', hint: '10 digit angka'),
              validator: _validateNpm,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: profileInputDecoration(
                'Nomor HP',
                hint: 'Contoh: 081234567890',
              ),
              validator: _validatePhone,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _faculty,
              isExpanded: true,
              decoration: profileInputDecoration('Fakultas'),
              items: [
                for (final faculty in facultyOptions)
                  DropdownMenuItem<String>(
                    value: faculty,
                    child: Text(
                      faculty.isEmpty ? 'Pilih fakultas' : faculty,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _faculty = value ?? ''),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _bio,
              minLines: 3,
              maxLines: 5,
              decoration: profileInputDecoration(
                'Bio',
                hint: 'Ceritakan sedikit tentang kamu (opsional)',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _photoUrl,
              keyboardType: TextInputType.url,
              decoration: profileInputDecoration(
                'URL foto profil',
                hint: 'https://...',
              ),
              validator: _validatePhotoUrl,
            ),
            const SizedBox(height: 4),
            const Text(
              'Kosongkan URL foto untuk memakai avatar inisial otomatis.',
              style: TextStyle(
                color: ProfileColors.textSoft,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      textInputAction: TextInputAction.next,
      decoration: profileInputDecoration(label),
      validator: validator,
    );
  }
}
