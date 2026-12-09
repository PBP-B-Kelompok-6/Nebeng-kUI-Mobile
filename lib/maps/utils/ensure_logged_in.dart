import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/auth/screens/login_page.dart';
import 'package:nebengkui_mobile/auth/services/auth_service.dart';

/// Memastikan pengguna sudah login. Bila belum, membuka [LoginPage] dan
/// mengembalikan `true` hanya jika login berhasil.
///
/// Dipakai sebelum aksi yang butuh akun: memberi star dan mengelola catatan.
/// Membaca daftar titik tidak butuh login.
Future<bool> ensureLoggedIn(BuildContext context, {AuthService? auth}) async {
  final service = auth ?? AuthService.instance;
  if (service.isLoggedIn) return true;

  final navigator = Navigator.of(context);
  final loggedIn = await navigator.push<bool>(
    MaterialPageRoute<bool>(builder: (context) => LoginPage(auth: service)),
  );
  return (loggedIn ?? false) && service.isLoggedIn;
}