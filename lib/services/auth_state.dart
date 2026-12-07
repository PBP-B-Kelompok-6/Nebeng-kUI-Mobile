import 'package:flutter/foundation.dart';
import 'package:nebengkui_mobile/services/api_client.dart';

class AuthState extends ChangeNotifier {
  AuthState(this._apiClient);

  final ApiClient _apiClient;

  String? _token;
  String? _username;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  Future<void> login(String username, String password) async {
    final cleanUsername = username.trim();
    final obtainedToken = await _apiClient.login(cleanUsername, password);
    _token = obtainedToken;
    _username = cleanUsername;
    notifyListeners();
  }

  Future<void> logout() async {
    final currentToken = _token;
    _token = null;
    _username = null;
    notifyListeners();

    if (currentToken != null && currentToken.isNotEmpty) {
      try {
        await _apiClient.logout(token: currentToken);
      } catch (_) {
        // Tetap bersihkan sesi lokal meskipun token di server sudah kedaluwarsa
      }
    }
  }
}
