import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/auth/services/auth_service.dart';

/// Halaman daftar akun. Kalau berhasil, halaman ditutup dengan hasil berupa
/// username baru (`Navigator.pop(context, username)`), supaya halaman login
/// bisa mengisinya otomatis.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.auth});

  final AuthService? auth;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const _formFields = <String>{
    'username',
    'email',
    'first_name',
    'last_name',
    'npm',
    'password1',
    'password2',
  };

  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _npm = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();
  late final AuthService _auth = widget.auth ?? AuthService.instance;

  /// Error per field dari server; dihapus ketika field diubah.
  final Map<String, String> _serverErrors = <String, String>{};

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _npm.dispose();
    _password1.dispose();
    _password2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
      _serverErrors.clear();
    });

    try {
      final username = await _auth.register(
        username: _username.text.trim(),
        email: _email.text.trim(),
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        npm: _npm.text.trim(),
        password1: _password1.text,
        password2: _password2.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(username);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        final unknown = <String>[];
        error.fieldErrors.forEach((key, value) {
          if (_formFields.contains(key)) {
            _serverErrors[key] = value;
          } else {
            unknown.add(value);
          }
        });
        _error = unknown.isEmpty
            ? error.message
            : '${error.message} ${unknown.join(' ')}';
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

  Widget _field({
    required String name,
    required String label,
    required TextEditingController controller,
    String? Function(String value)? validator,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffixIcon,
    int? maxLength,
    TextInputAction action = TextInputAction.next,
    VoidCallback? onSubmit,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        enabled: !_isSubmitting,
        obscureText: obscure,
        keyboardType: keyboardType,
        maxLength: maxLength,
        textInputAction: action,
        onFieldSubmitted: onSubmit == null ? null : (_) => onSubmit(),
        onChanged: (_) {
          if (_serverErrors.containsKey(name)) {
            setState(() {
              _serverErrors.remove(name);
            });
          }
        },
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          errorText: _serverErrors[name],
          suffixIcon: suffixIcon,
          counterText: '',
        ),
        validator: validator == null ? null : (value) => validator(value ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Buat akun Nebeng-kUI',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Akun ini juga bisa dipakai untuk masuk di versi web.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (_error != null) _ErrorBanner(message: _error!),
                  _field(
                    name: 'username',
                    label: 'Username',
                    controller: _username,
                    validator: (v) => v.trim().isEmpty
                        ? 'Username tidak boleh kosong.'
                        : null,
                  ),
                  _field(
                    name: 'email',
                    label: 'Email',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      final value = v.trim();
                      if (value.isEmpty) return 'Email tidak boleh kosong.';
                      if (!value.contains('@') || !value.contains('.')) {
                        return 'Format email tidak valid.';
                      }
                      return null;
                    },
                  ),
                  _field(
                    name: 'first_name',
                    label: 'Nama depan (opsional)',
                    controller: _firstName,
                  ),
                  _field(
                    name: 'last_name',
                    label: 'Nama belakang (opsional)',
                    controller: _lastName,
                  ),
                  _field(
                    name: 'npm',
                    label: 'NPM (opsional)',
                    controller: _npm,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                  ),
                  _field(
                    name: 'password1',
                    label: 'Password',
                    controller: _password1,
                    obscure: _obscurePassword,
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Tampilkan password'
                          : 'Sembunyikan password',
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    validator: (v) =>
                        v.length < 8 ? 'Password minimal 8 karakter.' : null,
                  ),
                  _field(
                    name: 'password2',
                    label: 'Konfirmasi password',
                    controller: _password2,
                    obscure: _obscurePassword,
                    action: TextInputAction.done,
                    onSubmit: () {
                      if (!_isSubmitting) _submit();
                    },
                    validator: (v) =>
                        v != _password1.text ? 'Konfirmasi tidak cocok.' : null,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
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
                        : const Text('Daftar'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Sudah punya akun?'),
                      TextButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Masuk'),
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Text(message, style: TextStyle(color: Colors.red.shade800)),
    );
  }
}
