import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';

/// Sidebar navigasi yang mengikuti desain halaman Profil & Reward.
///
/// Dipakai sebagai sidebar tetap di layar lebar dan sebagai isi Drawer di
/// layar sempit.
class ProfileSidebar extends StatelessWidget {
  const ProfileSidebar({
    super.key,
    required this.onHome,
    required this.onForum,
    required this.onMaps,
    required this.onReservation,
    required this.onProfile,
    this.onClose,
  });

  final VoidCallback onHome;
  final VoidCallback onForum;
  final VoidCallback onMaps;
  final VoidCallback onReservation;
  final VoidCallback onProfile;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ProfileColors.surface,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: ProfileColors.border)),
        ),
        child: SafeArea(
          right: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onHome,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: ProfileColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.directions_car_filled_rounded,
                                color: ProfileColors.primary,
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Flexible(
                              child: Text(
                                'Nebeng-kUI',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: ProfileColors.primary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (onClose != null)
                    IconButton(
                      onPressed: onClose,
                      tooltip: 'Tutup menu',
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),
              const SizedBox(height: 34),
              _SidebarItem(
                icon: Icons.forum_outlined,
                label: 'Forum Tebengan',
                onTap: onForum,
              ),
              _SidebarItem(
                icon: Icons.map_outlined,
                label: 'Peta Titik Kumpul',
                onTap: onMaps,
              ),
              _SidebarItem(
                icon: Icons.description_outlined,
                label: 'Reservasi & Chat',
                onTap: onReservation,
              ),
              _SidebarItem(
                icon: Icons.account_circle_outlined,
                label: 'Profil & Reward',
                selected: true,
                onTap: onProfile,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : const Color(0xFF4B5563);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? ProfileColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: selected
              ? ProfileColors.primaryDark.withValues(alpha: 0.24)
              : ProfileColors.primarySoft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 20, color: foreground),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
