import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/models/user_profile.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';

class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({
    super.key,
    required this.profile,
    required this.onEdit,
  });

  final UserProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(ProfileSizes.pagePadding),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFF5F3FF), Colors.white],
          stops: <double>[0, 0.7],
        ),
        border: Border.all(color: ProfileColors.border),
        borderRadius: BorderRadius.circular(ProfileSizes.cardRadius),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 480;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _ProfileAvatar(
                    size: compact ? 72 : 88,
                    photoUrl: profile.profilePicture,
                    initials: profile.initials,
                  ),
                  SizedBox(width: compact ? 16 : 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ProfileColors.text,
                            fontSize: compact ? 22 : 26,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'NPM: ${profile.npmDisplay}',
                          style: const TextStyle(
                            color: ProfileColors.textMuted,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: onEdit,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ProfileColors.primary,
                            side: const BorderSide(
                              color: ProfileColors.primary,
                              width: 1.2,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Edit Profil'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const Divider(height: 1, color: ProfileColors.border),
              const SizedBox(height: 22),
              _ProfileStats(profile: profile),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.size,
    required this.photoUrl,
    required this.initials,
  });

  final double size;
  final String photoUrl;
  final String initials;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: ProfileColors.primary,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: ProfileColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: ProfileColors.primary.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: photoUrl.trim().isEmpty
          ? fallback
          : Image.network(
              photoUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => fallback,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return fallback;
              },
            ),
    );
  }
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520
            ? 3
            : constraints.maxWidth >= 360
            ? 2
            : 1;
        const spacing = 16.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: 18,
          children: [
            SizedBox(
              width: itemWidth,
              child: _ProfileStat(
                label: 'STATUS AKUN',
                value: profile.statusDisplay,
                valueColor: profile.isActive
                    ? ProfileColors.success
                    : ProfileColors.danger,
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _ProfileStat(label: 'PERAN', value: profile.roleDisplay),
            ),
            SizedBox(
              width: itemWidth,
              child: _ProfileStat(
                label: 'BERGABUNG',
                value: profile.joinedDisplay,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.label,
    required this.value,
    this.valueColor = ProfileColors.text,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: ProfileColors.textSoft,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 14,
            height: 1.3,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
