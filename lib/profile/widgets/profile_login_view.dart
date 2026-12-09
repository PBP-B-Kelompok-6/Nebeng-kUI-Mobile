import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/auth/screens/register_page.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/services/profile_api_client.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_dialog_frame.dart';

/// Halaman masuk ringan khusus modul Profil & Reward.
///
/// Modul autentikasi global belum tersedia di cabang ini, jadi halaman profil
/// memakai endpoint `POST /api/v1/auth/login/` yang sama dengan web.
class ProfileLoginView extends StatefulWidget {
  const ProfileLoginView({
    super.key,
    required this.api,
    required this.onLoggedIn,
  });

  final ProfileApiClient api;
  final VoidCallback onLoggedIn;

  @override
  State<ProfileLoginView> createState() => _ProfileLoginViewState();
}

class _ProfileLoginViewState extends State<ProfileLoginView> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _openRegister() async {
    final registered = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (context) => const RegisterPage()),
    );
    if (registered == null || !mounted) return;

    setState(() {
      _username.text = registered;
      _password.clear();
      _error = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Akun berhasil dibuat. Silakan masuk.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await widget.api.login(_username.text.trim(), _password.text);
      if (!mounted) return;
      widget.onLoggedIn();
    } on ProfileApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.statusCode == 401
            ? error.message
            : 'Tidak dapat masuk. ${error.message}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Terjadi kesalahan tak terduga: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: ProfileColors.border),
              borderRadius: BorderRadius.circular(ProfileSizes.cardRadius),
              boxShadow: [
                BoxShadow(
                  color: ProfileColors.primary.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: ProfileColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_circle_outlined,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Masuk ke Profil & Reward',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ProfileColors.text,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Gunakan akun Nebeng-kUI yang sama dengan versi web '
                    'untuk melihat profil, saldo, dan kendaraanmu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ProfileColors.textMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_error != null) ProfileFormError(message: _error!),
                  TextFormField(
                    controller: _username,
                    enabled: !_isSubmitting,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    decoration: profileInputDecoration(
                      'Username',
                      hint: 'Username Nebeng-kUI',
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Username tidak boleh kosong.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    enabled: !_isSubmitting,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) {
                      if (!_isSubmitting) _submit();
                    },
                    decoration: profileInputDecoration('Password').copyWith(
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                        tooltip: _obscurePassword
                            ? 'Tampilkan password'
                            : 'Sembunyikan password',
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                      ),
                    ),
                    validator: (value) => (value ?? '').isEmpty
                        ? 'Password tidak boleh kosong.'
                        : null,
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: profilePrimaryButtonStyle().copyWith(
                      minimumSize: const WidgetStatePropertyAll<Size>(
                        Size.fromHeight(46),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Masuk'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun?',
                        style: TextStyle(
                          color: ProfileColors.textSoft,
                          fontSize: 12.5,
                        ),
                      ),
                      TextButton(
                        onPressed: _isSubmitting ? null : _openRegister,
                        child: const Text('Daftar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
