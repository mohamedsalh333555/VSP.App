import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../core/ui/tokens/vsp_tokens.dart';
import '../l10n/app_localizations.dart';
import '../data/models/booking_models.dart';

class RefundBadgeWidget extends StatelessWidget {
  final RefundChannel? channel;
  final String? refundReference;

  const RefundBadgeWidget._({
    required this.channel,
    required this.refundReference,
  });

  factory RefundBadgeWidget.fromBooking(Booking booking) {
    // A payment reference is not a refund reference. Do not guess the channel
    // from the original payment method or show an unsupported timing promise.
    final reference = booking.refundTransactionId?.trim();
    return RefundBadgeWidget._(
      channel: switch (booking.refundChannel?.trim().toLowerCase()) {
        'wallet' => RefundChannel.wallet,
        'card' => RefundChannel.card,
        'cash' => RefundChannel.cash,
        _ => null,
      },
      refundReference: reference == null || reference.isEmpty
          ? null
          : reference,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic =
        l10n == null || Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final badgeText = switch (channel) {
      RefundChannel.wallet => l10n?.refundChannelWalletBadge ?? 'مسترد للمحفظة',
      RefundChannel.card => l10n?.refundChannelCardBadge ?? 'مسترد بنكياً',
      RefundChannel.cash => l10n?.refundChannelCashBadge ?? 'مسترد نقداً',
      null => isArabic ? 'تم الاسترداد' : 'Refunded',
    };
    final copyToastText = l10n?.refIdCopied ?? 'تم نسخ رقم الإيصال';
    final Color channelColor = _channelColor(channel);

    final Color refTextColor = isDark
        ? VSPColors.textPrimary
        : VSPColors.textSecondary;
    final Color hintTextColor = isDark
        ? VSPColors.textSecondary
        : VSPColors.textMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // البادج الرئيسي
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: channelColor.withValues(alpha: isDark ? 0.15 : 0.1),
            borderRadius: BorderRadius.circular(VSPRadius.full),
            border: Border.all(color: channelColor.withValues(alpha: 0.45)),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: channelColor,
            ),
          ),
        ),

        // رقم الإيصال (لو موجود)
        if (refundReference != null) ...[
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: refundReference!));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(
                        Iconsax.tick_circle_copy,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(copyToastText),
                    ],
                  ),
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Iconsax.receipt_item_copy, size: 13, color: hintTextColor),
                const SizedBox(width: 4),
                Text(
                  'Ref: #$refundReference',
                  style: VSPTypography.numericStyle.copyWith(
                    fontSize: 11,
                    color: refTextColor,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Iconsax.copy_copy,
                  size: 11,
                  color: hintTextColor.withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Color _channelColor(RefundChannel? channel) => switch (channel) {
    RefundChannel.wallet => VSPColors.success,
    RefundChannel.card => VSPColors.info,
    RefundChannel.cash => VSPColors.warning,
    null => VSPColors.success,
  };
}
