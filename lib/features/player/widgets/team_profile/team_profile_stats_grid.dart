import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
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
            accentColor: VSPDSGamification.podiumGold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            totalMembersCount.toString(),
            l10n.members,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            team.championshipsWon.toString(),
            l10n.trophies,
            accentColor: VSPDSGamification.podiumGoldLight,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            team.wins.toString(),
            l10n.wins,
            accentColor: VSPDSColors.blue500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String value,
    String label, {
    Color? accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VSPRadius.md),
        gradient: VSPDSGamification.arenaCardGradient,
        border: Border.all(
          color: accentColor != null
              ? accentColor.withValues(alpha: 0.28)
              : VSPDSColors.white12,
        ),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: VSPTypography.numericStyle.copyWith(
                color: accentColor ?? VSPColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
