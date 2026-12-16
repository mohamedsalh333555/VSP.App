import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/providers/booking_provider.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';

class PlayerBookingCancelDialog {
  const PlayerBookingCancelDialog._();
  static final _inFlight = <String>{};

  static Future<void> show(BuildContext context, Booking booking) async {
    if (_inFlight.contains(booking.id)) return;
    final l10n = AppLocalizations.of(context)!;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        scrollable: true,
        title: Text(l10n.cancelBooking),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.cancelBookingConfirm),
            const SizedBox(height: VSPSpacing.md),
            Text(
              ar
                  ? 'لو كنت دفعت أونلاين، الخادم هو اللي بيحدد الاسترداد حسب سياسة الإلغاء. راجع حالة الحجز بعد الإلغاء.'
                  : 'If you paid online, the server determines any refund under the cancellation policy. Check the booking status after cancelling.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(l10n.keepBooking),
          ),
          PrimaryButton(
            text: l10n.cancel,
            color: VSPColors.error,
            textColor: VSPColors.background,
            onPressed: () => Navigator.pop(dialogCtx, true),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted || !_inFlight.add(booking.id)) {
      return;
    }
    final provider = context.read<BookingProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.cancelling),
          duration: const Duration(seconds: 1),
        ),
      );
      final success = await provider.cancelBooking(booking.id);
      if (!messenger.mounted) return;
      if (!success) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? l10n.cancelFailed),
            backgroundColor: VSPColors.error,
          ),
        );
        return;
      }

      Booking? latest;
      try {
        latest = await provider
            .getBookingById(booking.id)
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        // Cancellation succeeded; a failed read does not prove any refund.
      }
      if (!messenger.mounted) return;
      final state =
          latest?.id == booking.id && latest?.status == BookingStatus.cancelled
          ? latest?.effectivePaymentState
          : null;
      final amount = latest?.refundAmount;
      final confirmedAmount =
          state == 'refunded' && amount != null && amount.isFinite && amount > 0
          ? VSPFinancialFormatter.formatCurrency(
              amount,
              isArabic: ar,
              decimals: 2,
            )
          : null;
      final message = switch (state) {
        'refunded' =>
          confirmedAmount != null
              ? (ar
                    ? 'تم إلغاء الحجز وتأكيد استرداد $confirmedAmount.'
                    : 'Booking cancelled. A refund of $confirmedAmount was confirmed.')
              : (ar
                    ? 'تم إلغاء الحجز وتأكيد الاسترداد.'
                    : 'Booking cancelled. The refund was confirmed.'),
        'refund_pending' =>
          ar
              ? 'تم إلغاء الحجز. طلب الاسترداد قيد المعالجة.'
              : 'Booking cancelled. The refund is being processed.',
        'refund_failed' =>
          ar
              ? 'تم إلغاء الحجز، لكن الاسترداد لم يكتمل. راجع الدعم من تفاصيل الحجز.'
              : 'Booking cancelled, but the refund did not complete. Contact support from the booking details.',
        _ => ar ? 'تم إلغاء الحجز.' : 'Booking cancelled.',
      };
      messenger.showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    } finally {
      _inFlight.remove(booking.id);
    }
  }
}
