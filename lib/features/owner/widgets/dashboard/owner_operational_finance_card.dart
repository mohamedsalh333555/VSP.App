import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';

import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../shared/widgets/vsp_surface_style.dart';

/// Owner home finance panel.
/// Shows collected online revenue, available withdrawal balance,
/// and online pending/held amounts. Cash columns removed — 100% online payments only.
class OwnerOperationalFinanceCard extends StatelessWidget {
  final double collectedCash;   // kept for compat — always 0 for new bookings
  final double collectedOnline;
  final double cashDue;         // kept for compat — always 0 for new bookings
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
  final bool balanceKnown;
  final bool dailyKnown;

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
    this.balanceKnown = true,
    this.dailyKnown = true,
  });

  @override
  Widget build(BuildContext context) {
    final currency = isArabic ? 'ج.م' : 'EGP';
    String money(double value) => '${value.toStringAsFixed(2)} $currency';
    final theme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPDSSpacing.cardPadding),
      decoration: VspSurfaceStyle.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(isArabic ? 'الرصيد المتاح للتحصيل' : 'Available for withdrawal',
                style: theme.bodyMedium?.copyWith(color: VSPColors.textSecondary))),
            const Icon(Iconsax.wallet_3_copy, color: VSPColors.textSecondary),
          ]),
          const SizedBox(height: VSPDSSpacing.xs),
          Text(balanceKnown ? money(availableBalance) : '—', style: theme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: VSPDSSpacing.sm),
          if (dailyKnown) ...[
            const Divider(color: VSPColors.divider),
            _line(context, isArabic ? 'قيمة الحجوزات المدفوعة لمواعيد اليوم' : 'Paid bookings scheduled today', money(collectedOnline)),
            if (onlineHeld > 0.009)
              _line(context, isArabic ? 'مدفوع لمواعيد اليوم وغير متاح للسحب بعد' : 'Paid today’s slots, not yet withdrawable', money(onlineHeld)),
          ],
          const SizedBox(height: VSPDSSpacing.sm),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: balanceKnown && availableBalance > 0.009 ? onRequestPayout : null,
            style: ElevatedButton.styleFrom(backgroundColor: VSPColors.accent,
              foregroundColor: VSPDSColors.black, minimumSize: const Size(0, VSPDSizes.touchTarget),
              shape: const StadiumBorder()),
            child: Text(isArabic ? 'طلب تحصيل' : 'Request payout'),
          )),
          Wrap(spacing: VSPDSSpacing.xs, children: [
            TextButton(onPressed: onOpenLedger, child: Text(isArabic ? 'كشف الحساب' : 'Statement')),
            if (onOpenPayoutHistory != null)
              TextButton(onPressed: onOpenPayoutHistory,
                child: Text(isArabic ? 'سجل التحصيل' : 'Payout history', textAlign: TextAlign.center)),
          ]),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VSPSpacing.xs),
      child: Row(children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        const SizedBox(width: VSPSpacing.sm),
        Flexible(child: Text(value, textAlign: TextAlign.end, style: Theme.of(context).textTheme.titleSmall)),
      ]),
    );
  }
}
