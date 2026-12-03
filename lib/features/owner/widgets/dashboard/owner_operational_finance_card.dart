import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../shared/widgets/vsp_surface_style.dart';

/// Owner home finance panel.
/// Shows collected online revenue, available withdrawal balance,
/// and online pending/held amounts. Cash columns removed — 100% online payments only.
class OwnerOperationalFinanceCard extends StatelessWidget {
  final double collectedCash; // kept for compat — always 0 for new bookings
  final double collectedOnline;
  final double cashDue; // kept for compat — always 0 for new bookings
  final double onlinePending;
  final double onlineHeld;
  final double availableBalance;
  final double upcomingValue;
  final bool isProOwner;
  final VoidCallback onOpenLedger;
  final VoidCallback onRequestPayout;
  final VoidCallback? onOpenPayoutHistory;
  final VoidCallback? onUpgrade;
  final bool isArabic;

  const OwnerOperationalFinanceCard({
    super.key,
    this.collectedCash = 0.0,
    required this.collectedOnline,
    this.cashDue = 0.0,
    this.onlinePending = 0.0,
    this.onlineHeld = 0.0,
    required this.availableBalance,
    this.upcomingValue = 0.0,
    required this.isProOwner,
    required this.onOpenLedger,
    required this.onRequestPayout,
    this.onOpenPayoutHistory,
    this.onUpgrade,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final currency = isArabic ? 'ج.م' : 'EGP';
    final collectedTotal = collectedOnline; // cash always 0 — 100% online
    final hasBalance = availableBalance > 0.009;
    final dueTotal = onlinePending; // cashDue always 0
    final hasDueMoney = dueTotal > 0.009;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPDSSpacing.cardPadding),
      decoration: VspSurfaceStyle.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isArabic ? 'المتحصل اليوم' : 'Collected today',
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: VSPDSTypeScale.body,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onOpenLedger();
                },
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isArabic ? 'كشف الحساب' : 'Statement',
                      style: const TextStyle(
                        color: VSPColors.textSecondary,
                        fontSize: VSPDSTypeScale.label,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: VSPDSSpacing.xxs),
                    Icon(
                      isArabic ? Icons.arrow_back : Icons.arrow_forward,
                      size: 14,
                      color: VSPColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPDSSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    collectedTotal.toStringAsFixed(0),
                    style: const TextStyle(
                      fontSize: VSPDSTypeScale.heroValue,
                      fontWeight: FontWeight.w900,
                      color: VSPDSSemanticColors.textPrimary,
                      letterSpacing: -1.2,
                      height: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: VSPDSSpacing.xs),
              Text(
                currency,
                style: const TextStyle(
                  fontSize: VSPDSTypeScale.body,
                  fontWeight: FontWeight.w800,
                  color: VSPDSSemanticColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPDSSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: VSPDSSpacing.sm,
              vertical: VSPDSSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: VSPColors.surfaceAlt,
              borderRadius: BorderRadius.circular(VSPDSRadius.md),
              border: Border.all(color: VSPColors.divider),
            ),
            child: Row(
              children: [
                const Icon(
                  Iconsax.wallet_3_copy,
                  size: VSPDSizes.iconMd,
                  color: VSPDSSemanticColors.textSecondary,
                ),
                const SizedBox(width: VSPDSSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? 'جاهز للسحب الآن'
                            : 'Available for withdrawal',
                        style: const TextStyle(
                          color: VSPColors.textSecondary,
                          fontSize: VSPDSTypeScale.caption,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: VSPDSSpacing.xxs),
                      Text(
                        '${availableBalance.toStringAsFixed(0)} $currency',
                        style: const TextStyle(
                          color: VSPColors.textPrimary,
                          fontSize: VSPDSTypeScale.emphasizedValue,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    if (hasBalance) {
                      onRequestPayout();
                    } else {
                      VSPFeedback.showWarning(
                        context,
                        isArabic
                            ? 'لا يوجد رصيد متاح للسحب حالياً'
                            : 'No balance is currently available for withdrawal',
                      );
                    }
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      VSPDSAccessibility.minimumTapTarget,
                      VSPDSAccessibility.minimumTapTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: VSPDSSpacing.sm,
                      vertical: VSPDSSpacing.xs,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(VSPDSRadius.sm),
                    ),
                    backgroundColor: hasBalance
                        ? VSPColors.accent
                        : VSPDSColors.white05,
                    foregroundColor: hasBalance
                        ? VSPDSColors.black
                        : VSPDSSemanticColors.textSecondary,
                    textStyle: const TextStyle(
                      fontSize: VSPDSTypeScale.label,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  child: Text(isArabic ? 'سحب' : 'Withdraw'),
                ),
              ],
            ),
          ),
          if (onOpenPayoutHistory != null) ...[
            const SizedBox(height: VSPDSSpacing.xs),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                onOpenPayoutHistory!();
              },
              behavior: HitTestBehavior.opaque,
              child: Text(
                isArabic ? 'عرض سجل السحوبات' : 'View withdrawal history',
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VSPDSTypeScale.label,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: VSPDSSpacing.md),
          // Only online collected — no cash column
          _MoneySplit(
            icon: Iconsax.card_copy,
            label: isArabic ? 'أونلاين متحصل' : 'Online collected',
            value: collectedOnline,
            currency: currency,
          ),
          const SizedBox(height: VSPDSSpacing.md),
          _buildProCollectionIntelligence(
            currency: currency,
            cashDue: 0.0, // always 0 — no cash
            onlinePending: onlinePending,
            onlineHeld: onlineHeld,
            dueTotal: dueTotal,
            hasDueMoney: hasDueMoney,
          ),
          if (upcomingValue > 0.009) ...[
            const SizedBox(height: VSPDSSpacing.sm),
            Text(
              isArabic
                  ? 'الحجوزات القادمة المؤكدة: ${upcomingValue.toStringAsFixed(0)} $currency'
                  : 'Upcoming confirmed bookings: ${upcomingValue.toStringAsFixed(0)} $currency',
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontSize: VSPDSTypeScale.caption,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProCollectionIntelligence({
    required String currency,
    required double cashDue,
    required double onlinePending,
    required double onlineHeld,
    required double dueTotal,
    required bool hasDueMoney,
  }) {
    return Container(
      padding: const EdgeInsets.all(VSPDSSpacing.sm),
      decoration: BoxDecoration(
        color: VSPColors.inputFill,
        borderRadius: BorderRadius.circular(VSPDSRadius.md),
        border: Border.all(
          color: hasDueMoney
              ? VSPColors.warning.withValues(alpha: 0.45)
              : VSPColors.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Iconsax.money_remove_copy,
                size: 17,
                color: VSPColors.warning,
              ),
              const SizedBox(width: VSPDSSpacing.xs),
              Expanded(
                child: Text(
                  isArabic ? 'فلوس لسه ما اتحصلتش' : 'Money still to collect',
                  style: const TextStyle(
                    color: VSPColors.textPrimary,
                    fontSize: VSPDSTypeScale.label,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${dueTotal.toStringAsFixed(0)} $currency',
                style: TextStyle(
                  color: hasDueMoney
                      ? VSPColors.warning
                      : VSPColors.textSecondary,
                  fontSize: VSPDSTypeScale.body,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPDSSpacing.sm),
          // Only online pending — no cash column
          _MoneySplit(
            icon: Iconsax.card_copy,
            label: isArabic ? 'أونلاين غير محصل' : 'Online not collected',
            value: onlinePending,
            currency: currency,
            highlight: onlinePending > 0.009,
          ),
          if (onlineHeld > 0.009) ...[
            const SizedBox(height: VSPDSSpacing.xs),
            Text(
              isArabic
                  ? 'أونلاين متحصل لكن غير متاح للسحب بعد: ${onlineHeld.toStringAsFixed(0)} $currency'
                  : 'Online collected but not withdrawable yet: ${onlineHeld.toStringAsFixed(0)} $currency',
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontSize: VSPDSTypeScale.caption,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MoneySplit extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;
  final String currency;
  final bool highlight;

  const _MoneySplit({
    required this.icon,
    required this.label,
    required this.value,
    required this.currency,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VSPDSSpacing.sm,
        vertical: VSPDSSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: VSPColors.surfaceAlt,
        borderRadius: BorderRadius.circular(VSPDSRadius.md),
        border: Border.all(
          color: highlight
              ? VSPColors.warning.withValues(alpha: 0.40)
              : VSPColors.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 14,
                color: highlight ? VSPColors.warning : VSPColors.textSecondary,
              ),
              const SizedBox(width: VSPDSSpacing.xxs),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: VSPDSTypeScale.caption,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPDSSpacing.xxs),
          Text(
            '${value.toStringAsFixed(0)} $currency',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: VSPColors.textPrimary,
              fontSize: VSPDSTypeScale.title,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
