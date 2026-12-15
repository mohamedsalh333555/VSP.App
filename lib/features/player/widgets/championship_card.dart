import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../../core/constants/egypt_governorates.dart';
import '../../../core/services/sharing_service.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/app_date_formatter.dart';
import '../../../data/models.dart';
import '../../../shared/widgets/vsp_countdown_timer.dart';
import '../screens/championship_details_screen.dart';

class ChampionshipCard extends StatelessWidget {
  final Championship championship;
  final double? width;
  final EdgeInsetsGeometry? margin;

  const ChampionshipCard({
    super.key,
    required this.championship,
    this.width,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final int remainingTeams =
        (championship.maxTeams - championship.joinedTeams.length).clamp(
          0,
          championship.maxTeams,
        );

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChampionshipDetailsScreen(championship: championship),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(VSPRadius.md),
        child: Container(
          width: width ?? (MediaQuery.sizeOf(context).width - 32).clamp(250.0, 320.0),
          margin: margin ?? EdgeInsets.zero,
          decoration: BoxDecoration(
            color: VSPDSGamification.arenaSurface,
            border: Border.all(
              color: VSPColors.divider,
              width: 1.0,
            ),
            borderRadius: BorderRadius.circular(VSPRadius.md),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.10,
                  child: Image.asset(
                    VSPDSGamificationAssets.championshipBg,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        VSPDSGamification.arenaDark.withValues(alpha: 0.86),
                        VSPDSGamification.arenaSurface.withValues(alpha: 0.64),
                        VSPDSGamification.arenaDark.withValues(alpha: 0.88),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(VSPDSSpacing.md),
                child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildTypeBadge(AppLocalizations.of(context)!.tournament),
                      if (championship.governorate.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: VSPColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(VSPRadius.full),
                            border: Border.all(
                              color: VSPColors.divider,
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Iconsax.location_copy,
                                color: VSPColors.textSecondary,
                                size: 10,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                EgyptGovernorates.getLocalizedName(
                                  championship.governorate,
                                  Localizations.localeOf(context).languageCode ==
                                      'ar',
                                ),
                                style: const TextStyle(
                                  color: VSPColors.textSecondary,
                                  fontSize: VspTypeSize.micro,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: VspSpace.tight),
                Builder(
                  builder: (context) {
                    final isFull =
                        championship.isFull ||
                        championship.joinedTeams.length >=
                            championship.maxTeams;
                    final isCompleted = championship.status == 'completed';
                    final isArabic =
                        Localizations.localeOf(context).languageCode == 'ar';

                    String badgeText;
                    Color badgeColor;

                    if (isCompleted) {
                      badgeText = isArabic ? 'مكتملة' : 'COMPLETED';
                      badgeColor = VSPColors.textSecondary;
                    } else if (isFull) {
                      badgeText = AppLocalizations.of(
                        context,
                      )!.full.toUpperCase();
                      badgeColor = VSPColors.warning;
                    } else {
                      badgeText = AppLocalizations.of(
                        context,
                      )!.open.toUpperCase();
                      badgeColor = VSPColors.textSecondary;
                    }

                    return _buildStatusBadge(badgeText, badgeColor);
                  },
                ),
              ],
            ),
            const SizedBox(height: VSPSpacing.md),
            Row(
              children: [
                Image.asset(
                  VSPDSGamificationAssets.trophyChampionship,
                  width: 54,
                  height: 54,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: VSPDSGamification.podiumGold.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: VSPDSGamification.podiumGold.withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Iconsax.cup_copy,
                        color: VSPDSGamification.podiumGold,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: VSPSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        championship.name,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: VspTypeSize.section,
                          letterSpacing:
                              Localizations.localeOf(context).languageCode ==
                                  'ar'
                              ? 0.0
                              : 0.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        championship.type,
                        style: const TextStyle(
                          color: VSPColors.textSecondary,
                          fontWeight: FontWeight.bold,
                          fontSize: VspTypeSize.label,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Iconsax.share_copy,
                    color: VSPColors.textSecondary,
                    size: 18,
                  ),
                  onPressed: () => SharingService.shareChampionshipObject(
                    context: context,
                    championship: championship,
                  ),
                ),
              ],
            ),
            const SizedBox(height: VSPSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(VSPRadius.md),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final isArabic =
                            Localizations.localeOf(context).languageCode == 'ar';
                        final dateStr = AppDateFormatter.formatDayMonth(
                          championship.startDate,
                          isArabic ? 'ar' : 'en',
                        );
                        return _buildCompactInfo(
                          Iconsax.calendar_1_copy,
                          isArabic ? 'البداية' : 'START',
                          dateStr,
                        );
                      },
                    ),
                  ),
                  _buildDivider(),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final isArabic =
                            Localizations.localeOf(context).languageCode == 'ar';
                        return _buildCompactInfo(
                          Iconsax.cup_copy,
                          isArabic ? 'الجائزة' : 'PRIZE',
                          championship.grandPrize > 0
                              ? "${championship.grandPrize.toInt()} ${AppLocalizations.of(context)!.egCurrency}"
                              : (isArabic ? "كأس وميداليات" : "Cup & Medals"),
                        );
                      },
                    ),
                  ),
                  _buildDivider(),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final isArabic =
                            Localizations.localeOf(context).languageCode == 'ar';
                        return _buildCompactInfo(
                          Iconsax.card_copy,
                          isArabic ? 'الاشتراك' : 'FEE',
                          "${championship.entryFee.toInt()} ${AppLocalizations.of(context)!.egCurrency}",
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: VSPSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final stackActions = constraints.maxWidth < 280 &&
                    MediaQuery.textScalerOf(context).scale(1) > 1.25;
                final status = Builder(
                    builder: (context) {
                      final isArabic =
                          Localizations.localeOf(context).languageCode == 'ar';
                      final isCompleted = championship.status == 'completed';
                      final isFull =
                          championship.isFull ||
                          championship.joinedTeams.length >=
                              championship.maxTeams;

                      if (isCompleted) {
                        final hasWinner =
                            championship.championTeamName != null &&
                            championship.championTeamName!.isNotEmpty;
                        return Row(
                          children: [
                            const Icon(
                              Iconsax.cup_copy,
                              color: VSPColors.accent,
                              size: 16,
                            ),
                            const SizedBox(width: VspSpace.tight),
                            Expanded(
                              child: Text(
                                hasWinner
                                    ? (isArabic
                                          ? 'البطل: ${championship.championTeamName}'
                                          : 'Champion: ${championship.championTeamName}')
                                    : (isArabic
                                          ? 'البطولة مكتملة '
                                          : 'Tournament Completed '),
                                style: const TextStyle(
                                  color: VSPColors.accent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: VspTypeSize.label,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        );
                      } else if (isFull) {
                        return Text(
                          isArabic
                              ? 'البطولة مكتملة العدد '
                              : 'Tournament Full ',
                          style: const TextStyle(
                            color: VSPDSGamification.podiumGold,
                            fontWeight: FontWeight.bold,
                            fontSize: VspTypeSize.label,
                          ),
                        );
                      } else {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  "$remainingTeams",
                                  style: const TextStyle(
                                    color: VSPColors.accent,
                                    fontWeight: FontWeight.w900,
                                    fontSize: VspTypeSize.headline,
                                  ),
                                ),
                                const SizedBox(width: VSPSpacing.xs),
                                Flexible(
                                  child: Text(
                                    AppLocalizations.of(context)!.spotsLeft,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: VSPColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: VspTypeSize.micro,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (championship.status == 'open' &&
                                championship.startDate.isAfter(
                                  DateTime.now(),
                                )) ...[
                              const SizedBox(height: VSPSpacing.xs),
                              VSPCountdownTimer(
                                targetDate: championship.startDate,
                                isCompact: true,
                              ),
                            ],
                          ],
                        );
                      }
                    },
                  );
                final action = Builder(
                  builder: (context) {
                    final isFull =
                        championship.isFull ||
                        championship.joinedTeams.length >=
                            championship.maxTeams;
                    final isCompleted = championship.status == 'completed';
                    final isClosed = isFull || isCompleted;
                    final isArabic =
                        Localizations.localeOf(context).languageCode == 'ar';

                    return Container(
                      height: 42.0,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: isClosed
                            ? VSPColors.accent.withValues(alpha: 0.15)
                            : VSPColors.accent,
                        borderRadius: BorderRadius.circular(VSPRadius.button),
                        border: isClosed
                            ? Border.all(color: VSPColors.accent, width: 1.5)
                            : null,
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isClosed
                                  ? (isArabic
                                        ? 'عرض البطولة'
                                        : 'View Tournament')
                                  : AppLocalizations.of(context)!.join,
                              style: TextStyle(
                                color: isClosed
                                    ? VSPColors.accent
                                    : Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: VspTypeSize.bodySmall,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(width: VspSpace.tight),
                            Icon(
                              isArabic
                                  ? Iconsax.arrow_left_2_copy
                                  : Iconsax.arrow_right_1_copy,
                              size: 16,
                              color: isClosed ? VSPColors.accent : Colors.black,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
                if (stackActions) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      status,
                      const SizedBox(height: VSPSpacing.sm),
                      Align(alignment: AlignmentDirectional.centerEnd, child: action),
                    ],
                  );
                }
                return Row(
                  children: [Expanded(child: status), const SizedBox(width: VSPSpacing.sm), action],
                );
              },
            ),
                ],
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeBadge(String text) => Text(
    text,
    style: const TextStyle(
      color: Colors.white,
      fontSize: VspTypeSize.bodySmall,
      fontWeight: FontWeight.bold,
    ),
  );

  Widget _buildStatusBadge(String text, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: VspSpace.tight),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: VspTypeSize.micro,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
  );

  Widget _buildCompactInfo(IconData? icon, String headerTitle, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          headerTitle,
          style: const TextStyle(
            color: VSPDSGamification.arenaTextSecondary,
            fontSize: VspTypeSize.micro,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        Flexible(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: VspTypeSize.caption,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() =>
      Container(width: 1, height: 22, color: Colors.white10);
}
