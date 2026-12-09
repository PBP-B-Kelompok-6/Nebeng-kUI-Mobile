import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/dialogs/edit_profile_dialog.dart';
import 'package:nebengkui_mobile/profile/dialogs/redeem_dialog.dart';
import 'package:nebengkui_mobile/profile/dialogs/vehicle_form_dialog.dart';
import 'package:nebengkui_mobile/profile/models/profile_bundle.dart';
import 'package:nebengkui_mobile/profile/models/user_profile.dart';
import 'package:nebengkui_mobile/profile/models/vehicle.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/services/profile_api_client.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_identity_card.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_load_error_view.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_login_view.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_sidebar.dart';
import 'package:nebengkui_mobile/profile/widgets/profile_top_bar.dart';
import 'package:nebengkui_mobile/profile/widgets/reward_summary_card.dart';
import 'package:nebengkui_mobile/profile/widgets/vehicle_section.dart';
import 'package:nebengkui_mobile/reservasi/screens/inbox_reservasi_page.dart';
import 'package:nebengkui_mobile/screens/menu.dart';
import 'package:nebengkui_mobile/maps/maps_page.dart';
import 'package:nebengkui_mobile/forum/screens/forum_feed_screen.dart';

/// Halaman Profil & Reward.
///
/// Struktur visual mengikuti desain: sidebar, top bar CO2, kartu identitas,
/// kartu reward, dan daftar kendaraan. Pola state/API mengikuti
/// `myportofolio_mobile`: service HTTP terpisah, model `fromJson`,
/// dan state loading/error/refresh yang eksplisit.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.apiClient});

  /// Untuk pengujian atau injeksi client dengan cookie sesi tertentu.
  final ProfileApiClient? apiClient;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final ProfileApiClient _api;

  ProfileBundle? _bundle;
  ProfileApiException? _error;
  bool _isLoading = false;
  bool _needsLogin = false;

  @override
  void initState() {
    super.initState();
    _api = widget.apiClient ?? ProfileApiClient.instance;

    if (_api.hasSession) {
      _isLoading = true;
      // Ditunda satu microtask supaya setState pertama terjadi setelah build.
      Future<void>.microtask(_load);
    } else {
      _needsLogin = true;
    }
  }

  Future<void> _load() async {
    if (!_api.hasSession) {
      if (!mounted) return;
      setState(() {
        _needsLogin = true;
        _isLoading = false;
        _error = null;
      });
      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
        _needsLogin = false;
      });
    }

    try {
      final bundle = await _api.fetchProfileBundle();
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _error = null;
      });
    } on ProfileApiException catch (error) {
      if (!mounted) return;
      if (error.isUnauthorized) {
        _handleUnauthorized();
      } else if (_bundle == null) {
        setState(() {
          _error = error;
        });
      } else {
        _showSnack(error.message, isError: true);
      }
    } catch (error) {
      if (!mounted) return;
      final wrapped = ProfileApiException(
        0,
        'Terjadi kesalahan tak terduga: $error',
      );
      if (_bundle == null) {
        setState(() {
          _error = wrapped;
        });
      } else {
        _showSnack(wrapped.message, isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _handleUnauthorized() {
    if (!mounted) return;
    setState(() {
      _needsLogin = true;
      _bundle = null;
      _error = null;
      _isLoading = false;
    });
  }

  void _applyBundle(ProfileBundle bundle) {
    if (!mounted) return;
    setState(() {
      _bundle = bundle;
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? ProfileColors.danger : ProfileColors.text,
        ),
      );
  }

  void _closeDrawer() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  void _goTo(Widget page, {bool removeUntil = false}) {
    _closeDrawer();
    final route = MaterialPageRoute<void>(builder: (context) => page);
    if (removeUntil) {
      Navigator.of(context).pushAndRemoveUntil(route, (route) => false);
    } else {
      Navigator.of(context).pushReplacement(route);
    }
  }

  void _showModuleUnavailable(String module) {
    _closeDrawer();
    _showSnack('$module belum tersedia di cabang ini.');
  }

  Future<void> _openEditProfile() async {
    final current = _bundle;
    if (current == null) return;

    final updated = await showDialog<UserProfile>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          EditProfileDialog(api: _api, profile: current.profile),
    );
    if (updated == null || !mounted) return;

    _applyBundle(current.copyWith(profile: updated));
    _showSnack('Profil berhasil diperbarui.');
  }

  Future<void> _openAddVehicle() async {
    final current = _bundle;
    if (current == null) return;

    final created = await showDialog<Vehicle>(
      context: context,
      barrierDismissible: false,
      builder: (context) => VehicleFormDialog(api: _api),
    );
    if (created == null || !mounted) return;

    _applyBundle(
      current.copyWith(vehicles: <Vehicle>[created, ...current.vehicles]),
    );
    _showSnack('Kendaraan berhasil ditambahkan.');
    await _refreshProfileOnly();
  }

  Future<void> _openEditVehicle(Vehicle vehicle) async {
    final current = _bundle;
    if (current == null) return;

    final updated = await showDialog<Vehicle>(
      context: context,
      barrierDismissible: false,
      builder: (context) => VehicleFormDialog(api: _api, vehicle: vehicle),
    );
    if (updated == null || !mounted) return;

    _applyBundle(
      current.copyWith(
        vehicles: current.vehicles
            .map((item) => item.id == updated.id ? updated : item)
            .toList(),
      ),
    );
    _showSnack('Kendaraan berhasil diperbarui.');
    await _refreshProfileOnly();
  }

  Future<void> _deleteVehicle(Vehicle vehicle) async {
    final current = _bundle;
    if (current == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus kendaraan?'),
        content: Text(
          '${vehicle.name} (${vehicle.plateNumber}) akan dihapus dari '
          'daftar kendaraanmu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: ProfileColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteVehicle(vehicle.id);
      if (!mounted) return;
      final latest = _bundle ?? current;
      _applyBundle(
        latest.copyWith(
          vehicles: latest.vehicles
              .where((item) => item.id != vehicle.id)
              .toList(),
        ),
      );
      _showSnack('Kendaraan berhasil dihapus.');
      await _refreshProfileOnly();
    } on ProfileApiException catch (error) {
      if (error.isUnauthorized) {
        _handleUnauthorized();
      } else {
        _showSnack(error.message, isError: true);
      }
    } catch (error) {
      _showSnack('Gagal menghapus kendaraan: $error', isError: true);
    }
  }

  Future<void> _openRedeem() async {
    final current = _bundle;
    if (current == null || current.profile.exchangeLots <= 0) return;

    final result = await showDialog<RedeemResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => RedeemDialog(api: _api, profile: current.profile),
    );
    if (result == null || !mounted) return;

    _applyBundle(current.copyWith(profile: result.profile));
    _showSnack(result.message);
  }

  Future<void> _refreshProfileOnly() async {
    try {
      final profile = await _api.fetchProfile();
      if (!mounted) return;
      final current = _bundle;
      if (current != null) {
        _applyBundle(current.copyWith(profile: profile));
      }
    } on ProfileApiException catch (error) {
      if (error.isUnauthorized) _handleUnauthorized();
    } catch (_) {
      // Perubahan kendaraan sudah berhasil; kegagalan sinkronisasi profil
      // tidak perlu menggagalkan keseluruhan aksi.
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk kembali untuk melihat profil dan reward.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: ProfileColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.logout();
    } catch (_) {
      // Cookie lokal tetap dibersihkan oleh ProfileApiClient.logout().
    }
    if (!mounted) return;
    setState(() {
      _bundle = null;
      _needsLogin = true;
      _error = null;
    });
  }

  void _handleTopBarAction(ProfileTopBarAction action) {
    switch (action) {
      case ProfileTopBarAction.editProfile:
        _openEditProfile();
        break;
      case ProfileTopBarAction.refresh:
        _load();
        break;
      case ProfileTopBarAction.logout:
        _logout();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= ProfileSizes.wideBreakpoint;
        final profile = _bundle?.profile;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: ProfileColors.background,
          drawer: isWide
              ? null
              : Drawer(
                  width: 280,
                  backgroundColor: ProfileColors.surface,
                  child: ProfileSidebar(
                    onHome: () => _goTo(const MyHomePage(), removeUntil: true),
                    onForum: () => _goTo(const ForumFeedScreen()),
                    onMaps: () => _goTo(const MapsPage()),
                    onReservation: () => _goTo(const InboxReservasiPage()),
                    onProfile: _closeDrawer,
                    onClose: _closeDrawer,
                  ),
                ),
          body: SafeArea(
            child: Row(
              children: [
                if (isWide)
                  SizedBox(
                    width: ProfileSizes.sidebarWidth,
                    child: ProfileSidebar(
                      onHome: () =>
                          _goTo(const MyHomePage(), removeUntil: true),
                      onForum: () => _goTo(const ForumFeedScreen()),
                      onMaps: () => _goTo(const MapsPage()),
                      onReservation: () => _goTo(const InboxReservasiPage()),
                      onProfile: () {},
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProfileTopBar(
                        co2Saved: profile?.co2Saved ?? 0,
                        initials: profile?.initials ?? '?',
                        showMenuButton: !isWide,
                        onMenuTap: () =>
                            _scaffoldKey.currentState?.openDrawer(),
                        isLoggedIn: profile != null,
                        onAction: _handleTopBarAction,
                      ),
                      if (_isLoading && _bundle != null)
                        const LinearProgressIndicator(
                          minHeight: 2,
                          color: ProfileColors.primary,
                          backgroundColor: ProfileColors.primarySoft,
                        ),
                      Expanded(child: _buildBody()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_needsLogin) {
      return ProfileLoginView(
        api: _api,
        onLoggedIn: () {
          if (!mounted) return;
          setState(() {
            _needsLogin = false;
          });
          _load();
        },
      );
    }

    if (_isLoading && _bundle == null) {
      return const Center(
        child: CircularProgressIndicator(color: ProfileColors.primary),
      );
    }

    final error = _error;
    if (error != null && _bundle == null) {
      return ProfileLoadErrorView(message: error.message, onRetry: _load);
    }

    final bundle = _bundle;
    if (bundle == null) {
      return ProfileLoadErrorView(
        message: 'Data profil belum tersedia.',
        onRetry: _load,
      );
    }

    return _buildContent(bundle);
  }

  Widget _buildContent(ProfileBundle bundle) {
    return RefreshIndicator(
      onRefresh: _load,
      color: ProfileColors.primary,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth >= 700 ? 32.0 : 16.0;

          return SingleChildScrollView(
            key: const ValueKey<String>('profile-scroll'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 22,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ProfileSizes.contentMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileIdentityCard(
                      profile: bundle.profile,
                      onEdit: _openEditProfile,
                    ),
                    const SizedBox(height: 32),
                    RewardSummaryCard(
                      profile: bundle.profile,
                      onRedeem: _openRedeem,
                    ),
                    const SizedBox(height: 32),
                    VehicleSection(
                      vehicles: bundle.vehicles,
                      onAdd: _openAddVehicle,
                      onEdit: _openEditVehicle,
                      onDelete: _deleteVehicle,
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
