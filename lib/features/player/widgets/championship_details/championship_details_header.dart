import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/ui/vsp_ui.dart';
import '../../../../data/models.dart';
import '../../../../shared/widgets/vsp_countdown_timer.dart';
import '../../../../shared/widgets/vsp_icon_badge.dart';

/// بطاقة إحصائية مدمجة لبيانات البطولة
class ChampionshipStatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const ChampionshipStatCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        decoration: BoxDecoration(
          color: VSPColors.background,
          borderRadius: BorderRadius.circular(VSPRadius.md),
          border: Border.all(color: VSPColors.divider, width: 0.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(height: VSPSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.tiny),
                maxLines: 1,
              ),
            ),
            const SizedBox(height: VspSpace.hairline),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(color: VSPColors.textPrimary, fontWeight: FontWeight.bold, fontSize: VspTypeSize.caption),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ترويسة تفاصيل البطولة الزجاجية الفاخرة (الشعار، الحالة، العداد التنازلي، توثيق تسليم الجوائز، وشريط الإحصائيات)
class ChampionshipDetailsHeader extends StatelessWidget {
  final Championship championship;
  final bool isFull;
  final String startDateDisplay;

  const ChampionshipDetailsHeader({
    super.key,
    required this.championship,
    required this.isFull,
    required this.startDateDisplay,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(VSPSpacing.md),
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        gradient: VSPDSGamification.arenaCardGradient,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(
          color: VSPDSGamification.podiumGold.withValues(alpha: 0.25),
        ),
        boxShadow: const [VSPDSElevation.subtle],
      ),
      child: Column(
        children: [
          Row(
            children: [
              championship.logoUrl.isNotEmpty
                  ? Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: VSPDSGamification.podiumGold,
                          width: 1.5,
                        ),
                      ),
                      child: ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: championship.logoUrl,
                          memCacheWidth: 150,
                          memCacheHeight: 150,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => const VSPIconBadge(
                            icon: Iconsax.cup_copy,
                            color: VSPDSGamification.podiumGold,
                            size: 50,
                            iconSize: 24,
                            hasBorder: true,
                          ),
                        ),
                      ),
                    )
                  : const VSPIconBadge(
                      icon: Iconsax.cup_copy,
                      color: VSPDSGamification.podiumGold,
                      size: 50,
                      iconSize: 24,
                      hasBorder: true,
                    ),
              const SizedBox(width: VSPSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      championship.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: VSPColors.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: VspSpace.hairline),
                    Row(
                      children: [
                        const Icon(Iconsax.location_copy, color: VSPColors.textSecondary, size: 12),
                        const SizedBox(width: VSPSpacing.xs),
                        Text(
                          championship.governorate.isNotEmpty
                              ? EgyptGovernorates.getLocalizedName(
                                  championship.governorate,
                                  isArabic,
                                )
                              : (isArabic ? 'مصر' : 'Egypt'),
                          style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Builder(
                builder: (context) {
                  final status = championship.status.trim().toLowerCase();
                  String label;
                  Color color;
                  if (status == 'cancelled') {
                    label = isArabic ? 'ملغاة' : 'Cancelled';
                    color = VSPColors.error;
                  } else if (status == 'completed') {
                    label = isArabic ? 'مكتملة' : 'Completed';
                    color = VSPColors.textSecondary;
                  } else if (status == 'ongoing') {
                    label = isArabic ? 'جارية' : 'Ongoing';
                    color = VSPColors.accent;
                  } else if (isFull || status == 'full') {
                    label = isArabic ? 'مكتمل العدد' : 'Full';
                    color = VSPColors.warning;
                  } else {
                    label = isArabic ? 'مفتوح للتسجيل' : 'Registration open';
                    color = VSPColors.accent;
                  }

                  return VSPStatusPill(
                    label: label,
                    color: color,
                    icon: status == 'cancelled'
                        ? Iconsax.close_circle_copy
                        : status == 'completed'
                            ? Iconsax.tick_circle_copy
                            : status == 'ongoing'
                                ? Icons.play_circle_outline
                                : (isFull || status == 'full')
                                    ? Iconsax.people_copy
                                    : Icons.edit_outlined,
                  );
                },
              ),
            ],
          ),
          if (championship.status == 'open' && !isFull && championship.startDate.isAfter(DateTime.now())) ...[
            const SizedBox(height: VSPSpacing.md),
            VSPCountdownTimer(targetDate: championship.startDate),
          ],
          if (championship.status == 'completed') ...[
            const SizedBox(height: VSPSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: championship.prizeDelivered
                    ? VSPColors.success.withValues(alpha: 0.1)
                    : VSPColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(
                  color: championship.prizeDelivered
                      ? VSPColors.success.withValues(alpha: 0.3)
                      : VSPColors.warning.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    championship.prizeDelivered ? Iconsax.verify_copy : Iconsax.clock_copy,
                    color: championship.prizeDelivered ? VSPColors.success : VSPColors.warning,
                    size: 18,
                  ),
                  const SizedBox(width: VSPSpacing.sm),
                  Expanded(
                    child: Text(
                      championship.prizeDelivered
                          ? (isArabic
                              ? 'تم تسليم الجائزة المالية للبطل وتوثيقها رسمياً'
                              : 'Prize officially delivered to champion')
                          : (isArabic
                              ? 'بانتظار تسليم الجائزة المالية للبطل'
                              : 'Pending prize delivery to champion'),
                      style: TextStyle(
                        color: championship.prizeDelivered ? VSPColors.success : VSPColors.warning,
                        fontSize: VspTypeSize.label,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: VSPSpacing.lg),
          // Stats Grid
          Row(
            children: [
              ChampionshipStatCard(
                icon: Iconsax.cup_copy,
                iconColor: VSPColors.accent,
                label: isArabic ? 'الجائزة' : 'Prize',
                value: championship.prizePool > 0
                    ? '${championship.prizePool.toInt()} ${isArabic ? "ج.م" : "EGP"}'
                    : (championship.grandPrize > 0
                        ? '${championship.grandPrize.toInt()} ${isArabic ? "ج.م" : "EGP"}'
                        : (isArabic ? 'كأس وميداليات' : 'Cup & Medals')),
              ),
              const SizedBox(width: VSPSpacing.sm),
              ChampionshipStatCard(
                icon: Iconsax.card_copy,
                iconColor: VSPColors.accent,
                label: isArabic ? 'رسوم الاشتراك' : 'Entry Fee',
                value: '${championship.entryFee.toInt()} ${isArabic ? "ج.م" : "EGP"}',
              ),
              const SizedBox(width: VSPSpacing.sm),
              ChampionshipStatCard(
                icon: Iconsax.calendar_1_copy,
                iconColor: VSPColors.accent,
                label: isArabic ? 'الموعد' : 'Date',
                value: startDateDisplay,
              ),
              const SizedBox(width: VSPSpacing.sm),
              ChampionshipStatCard(
                icon: Iconsax.people_copy,
                iconColor: VSPColors.accent,
                label: isArabic ? 'الفرق' : 'Teams',
                value: '${championship.joinedTeams.length}/${championship.maxTeams}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
