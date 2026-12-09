import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/models/user_profile.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';
import 'package:nebengkui_mobile/profile/utils/formatters.dart';

class RewardSummaryCard extends StatelessWidget {
  const RewardSummaryCard({
    super.key,
    required this.profile,
    required this.onRedeem,
  });

  final UserProfile profile;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(ProfileSizes.pagePadding),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[ProfileColors.primary, Color(0xFF8A4DFF)],
        ),
        borderRadius: BorderRadius.circular(ProfileSizes.cardRadius),
        boxShadow: [
          BoxShadow(
            color: ProfileColors.primary.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RewardStats(profile: profile),
          const SizedBox(height: 22),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.22)),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final note = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tiap ${profile.pointsPerExchange} poin bisa ditukar '
                    'menjadi ${formatRupiah(profile.rupiahPerExchange)} saldo.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.94),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    profile.rewardNote,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              );

              if (profile.exchangeLots <= 0) {
                return note;
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: note),
                  const SizedBox(width: 16),
                  OutlinedButton(
                    onPressed: onRedeem,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Tukar ke Saldo'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: profile.exchangeProgress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardStats extends StatelessWidget {
  const _RewardStats({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final stats = <Widget>[
      _RewardStat(
        label: 'Total Eco-Points',
        value: '${profile.rewardPoints}',
        suffix: 'Pts',
      ),
      _RewardStat(label: 'Saldo', value: profile.balanceDisplay),
      _RewardStat(
        label: 'Tebengan selesai',
        value: '${profile.rideCount}',
        suffix: 'kali',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 500) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < stats.length; index++) ...[
                if (index > 0) const SizedBox(height: 12),
                stats[index],
              ],
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < stats.length; index++) ...[
                if (index > 0) const SizedBox(width: 16),
                Expanded(child: stats[index]),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _RewardStat extends StatelessWidget {
  const _RewardStat({required this.label, required this.value, this.suffix});

  final String label;
  final String value;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 3),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                if (suffix != null)
                  TextSpan(
                    text: ' $suffix',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
