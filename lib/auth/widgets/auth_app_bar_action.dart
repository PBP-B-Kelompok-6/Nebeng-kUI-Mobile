import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/auth/screens/login_page.dart';
import 'package:nebengkui_mobile/auth/services/auth_service.dart';

/// Tombol Masuk / Keluar untuk `AppBar.actions`, bisa dipakai semua modul.
///
/// ```dart
/// AppBar(actions: const [AuthAppBarAction()])
/// ```
class AuthAppBarAction extends StatelessWidget {
  const AuthAppBarAction({super.key, this.auth});

  final AuthService? auth;

  Future<void> _logout(BuildContext context, AuthService service) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await service.logout();
      messenger.showSnackBar(
        const SnackBar(content: Text('Kamu sudah keluar.')),
      );
    } on AuthException catch (error) {
      // Sesi lokal tetap dibersihkan oleh AuthService.logout().
      messenger.showSnackBar(
        SnackBar(
          content: Text('Keluar di perangkat ini berhasil. (${error.message})'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = auth ?? AuthService.instance;

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        if (service.isLoggedIn) {
          final name = service.username;
          return IconButton(
            tooltip: name == null ? 'Keluar' : 'Keluar ($name)',
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context, service),
          );
        }

        return TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.white),
          icon: const Icon(Icons.login),
          label: const Text('Masuk'),
          onPressed: () {
            Navigator.of(context).push<bool>(
              MaterialPageRoute<bool>(
                builder: (context) => LoginPage(auth: service),
              ),
            );
          },
        );
      },
    );
  }
}
