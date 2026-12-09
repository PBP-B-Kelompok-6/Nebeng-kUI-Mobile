import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/utils/formatters.dart';

enum ProfileTopBarAction { editProfile, refresh, logout }

class ProfileTopBar extends StatelessWidget {
  const ProfileTopBar({
    super.key,
    required this.co2Saved,
    required this.initials,
    required this.showMenuButton,
    required this.onMenuTap,
    required this.isLoggedIn,
    required this.onAction,
  });

  final double co2Saved;
  final String initials;
  final bool showMenuButton;
  final VoidCallback onMenuTap;
  final bool isLoggedIn;
  final ValueChanged<ProfileTopBarAction> onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: ProfileColors.surface,
        border: Border(bottom: BorderSide(color: ProfileColors.border)),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            IconButton(
              onPressed: onMenuTap,
              tooltip: 'Buka menu',
              icon: const Icon(Icons.menu_rounded),
              color: ProfileColors.text,
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Row(
              children: [
                const Icon(
                  Icons.energy_savings_leaf_outlined,
                  color: ProfileColors.teal,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${formatKilograms(co2Saved)} CO2 Saved',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ProfileColors.teal,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<ProfileTopBarAction>(
            tooltip: 'Menu akun',
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onSelected: onAction,
            itemBuilder: (context) => [
              if (isLoggedIn) ...[
                const PopupMenuItem(
                  value: ProfileTopBarAction.editProfile,
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Edit Profil'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: ProfileTopBarAction.refresh,
                  child: Row(
                    children: [
                      Icon(Icons.refresh_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Muat Ulang'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: ProfileTopBarAction.logout,
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: ProfileColors.danger,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Keluar',
                        style: TextStyle(color: ProfileColors.danger),
                      ),
                    ],
                  ),
                ),
              ] else
                const PopupMenuItem(
                  value: ProfileTopBarAction.refresh,
                  child: Row(
                    children: [
                      Icon(Icons.login_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Muat Ulang / Masuk'),
                    ],
                  ),
                ),
            ],
            child: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ProfileColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: ProfileColors.primary.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
