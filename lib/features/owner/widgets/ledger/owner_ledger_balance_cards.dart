import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';

/// Card displaying withdrawable digital balance and payout action.
class OwnerDigitalBalanceCard extends StatelessWidget {
  final double digitalBalance;
  final bool isAr;
  final VoidCallback onRequestPayout;
  final bool canRequestPayout;
  final VoidCallback? onTrackPayout;
  final String? payoutReadHint;

  /// عدد الحجوزات المكتملة (اختياري — يُعرض كشرح للرصيد)
  final int? completedBookingsCount;

  /// المسحوب مسبقاً (اختياري — يُعرض كشرح)
  final double? totalWithdrawn;

  /// أرباح مباريات قادمة مؤكدة (غير متاحة للسحب حتى اكتمال المباراة)
  final double? upcomingOnlineRevenue;
  /// إجمالي قيمة الساعات المجانية الممولة من VSP
  final double? vspFundedAwardsAmount;
  /// عدد الساعات المجانية برعاية الملعب
  final int? sponsorFreeHoursCount;

  const OwnerDigitalBalanceCard({
    super.key,
    required this.digitalBalance,
    required this.isAr,
    required this.onRequestPayout,
    this.canRequestPayout = true,
    this.onTrackPayout,
    this.payoutReadHint,
    this.completedBookingsCount,
    this.totalWithdrawn,
    this.upcomingOnlineRevenue,
    this.vspFundedAwardsAmount,
    this.sponsorFreeHoursCount,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasDetails =
        (completedBookingsCount != null && completedBookingsCount! > 0) ||
        (totalWithdrawn != null && totalWithdrawn! > 0);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(VSPSpacing.grid2),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.card),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              isAr ? 'الرصيد الإلكتروني المتاح' : 'Available Digital Balance',
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: VspTypeSize.bodySmall,
              ),
            ),
          ),
          const SizedBox(height: VSPSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              VSPFinancialFormatter.formatCurrency(digitalBalance, isArabic: isAr, decimals: 2),
              style: VSPTypography.priceHero.copyWith(
                color: VSPColors.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: VSPSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              isAr
                  ? 'صافي مستحق المالك بعد خصم 5% عمولة VSP (لا تُخصم رسوم دفع اللاعب)'
                  : 'Net owner earnings after 5% VSP fee (player gateway fees excluded)',
              style: const TextStyle(
                color: VSPColors.textSecondary,
                fontSize: VspTypeSize.label,
                height: 1.4,
              ),
            ),
          ),
          // ✅ سطر توضيحي يشرح مصدر الرصيد لتجنب قلق المالك
          if (hasDetails) ...{const SizedBox(height: VspSpace.tight), _buildSourceHint()},
          if (upcomingOnlineRevenue != null && upcomingOnlineRevenue! > 0) ...[
            const SizedBox(height: VSPSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: VSPColors.surfaceAlt,
                borderRadius: BorderRadius.circular(VSPRadius.sm),
                border: Border.all(
                  color: VSPColors.divider.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: VSPColors.textSecondary,
                  ),
                  const SizedBox(width: VspSpace.tight),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'مباريات قادمة مؤكدة: ${upcomingOnlineRevenue!.toStringAsFixed(0)} ج.م (تتاح للسحب بعد انتهاء موعد اللعب)'
                          : 'Upcoming confirmed: ${upcomingOnlineRevenue!.toStringAsFixed(0)} EGP (available after match)',
                      style: const TextStyle(
                        color: VSPColors.textSecondary,
                        fontSize: VspTypeSize.caption,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if ((vspFundedAwardsAmount != null && vspFundedAwardsAmount! > 0) ||
              (sponsorFreeHoursCount != null && sponsorFreeHoursCount! > 0)) ...[
            const SizedBox(height: VSPSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: VSPColors.surfaceAlt,
                borderRadius: BorderRadius.circular(VSPRadius.sm),
                border: Border.all(color: VSPColors.divider.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.card_giftcard_rounded, size: 14, color: VSPColors.medalGold),
                  const SizedBox(width: VspSpace.tight),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'ساعات جوائز مجانية: ${vspFundedAwardsAmount != null && vspFundedAwardsAmount! > 0 ? 'تمويل VSP ${vspFundedAwardsAmount!.toStringAsFixed(0)} ج.م' : ''}${sponsorFreeHoursCount != null && sponsorFreeHoursCount! > 0 ? ' • رعاية الملعب ($sponsorFreeHoursCount)' : ''}'
                          : 'Free Hour Rewards: ${vspFundedAwardsAmount != null && vspFundedAwardsAmount! > 0 ? 'VSP-funded ${vspFundedAwardsAmount!.toStringAsFixed(0)} EGP' : ''}${sponsorFreeHoursCount != null && sponsorFreeHoursCount! > 0 ? ' • Sponsor-funded ($sponsorFreeHoursCount)' : ''}',
                      style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.caption),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (onTrackPayout != null || (digitalBalance > 0 && canRequestPayout)) ...[
            const SizedBox(height: VSPSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onTrackPayout ?? onRequestPayout,
                style: FilledButton.styleFrom(
                  backgroundColor: VSPColors.accent,
                  foregroundColor: VSPColors.background,
                  minimumSize: const Size(0, VSPSize.buttonHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(VSPRadius.button),
                  ),
                ),
                child: Text(
                  onTrackPayout != null
                      ? (isAr ? 'تابع طلبك' : 'Track your request')
                      : (isAr ? 'طلب تسوية وسحب الرصيد' : 'Request Payout Settlement'),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ] else if (payoutReadHint != null) ...[
            const SizedBox(height: VSPSpacing.sm),
            Text(
              payoutReadHint!,
              style: const TextStyle(color: VSPColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSourceHint() {
    final parts = <String>[];
    if (completedBookingsCount != null && completedBookingsCount! > 0) {
      parts.add(
        isAr
            ? 'من ${completedBookingsCount!} حجز مكتمل'
            : 'from $completedBookingsCount completed booking${completedBookingsCount! > 1 ? 's' : ''}',
      );
    }
    if (totalWithdrawn != null && totalWithdrawn! > 0) {
      parts.add(
        isAr
            ? 'بعد خصم ${totalWithdrawn!.toStringAsFixed(0)} ج.م تم سحبها مسبقاً'
            : 'after ${totalWithdrawn!.toStringAsFixed(0)} EGP previously withdrawn',
      );
    }
    final hint = parts.join(' — ');
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        hint,
        style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.caption),
      ),
    );
  }
}

/// Card displaying pitch cash collected on-site.
class OwnerPitchCashCard extends StatelessWidget {
  final double pitchCash;
  final bool isAr;

  const OwnerPitchCashCard({
    super.key,
    required this.pitchCash,
    required this.isAr,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(VSPSpacing.grid2),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.card),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'إجمالي التحصيل النقدي' : 'Pitch Cash Collected',
                style: const TextStyle(
                  color: VSPColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: VspTypeSize.body,
                ),
              ),
              const SizedBox(height: VspSpace.hairline),
              Text(
                isAr ? 'تم استلامها كاش بالملعب' : 'Received in cash at pitch',
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.caption,
                ),
              ),
            ],
          ),
          Text(
            VSPFinancialFormatter.formatCurrency(pitchCash, isArabic: isAr, decimals: 2),
            style: VSPTypography.priceHero,
          ),
        ],
      ),
    );
  }
}
