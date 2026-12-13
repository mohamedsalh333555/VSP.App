import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';

/// Dark metallic telemetry grid for Public Team Profile statistics.
class TeamProfileStatsGrid extends StatelessWidget {
  final Team team;
  final int totalMembersCount;

  const TeamProfileStatsGrid({
    super.key,
    required this.team,
    required this.totalMembersCount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            team.points.toString(),
            l10n.points,

          ),
        ),
        const SizedBox(width: VSPSpacing.sm),
        Expanded(
          child: _buildStatCard(
            totalMembersCount.toString(),
            l10n.members,
          ),
        ),
        const SizedBox(width: VSPSpacing.sm),
        Expanded(
          child: _buildStatCard(
            team.championshipsWon.toString(),
            l10n.trophies,

          ),
        ),
        const SizedBox(width: VSPSpacing.sm),
        Expanded(
          child: _buildStatCard(
            team.wins.toString(),
            l10n.wins,

          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String value,
    String label,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: VSPTypography.numericStyle.copyWith(
                color: VSPColors.textPrimary,
                fontSize: VspTypeSize.headlineLarge,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: VSPSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontSize: VspTypeSize.caption,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
