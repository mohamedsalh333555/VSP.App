import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';

class PlayerBookingCancelDialog {
  const PlayerBookingCancelDialog._();

  static Future<void> show(BuildContext context, Booking booking) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final refundGuidance = isArabic
        ? 'لو دفعت أونلاين، تابع حالة الاسترداد والمبلغ المسجّل من سجل الحجوزات بعد الإلغاء.'
        : 'If you paid online, check your booking history after cancellation for the refund status and recorded amount.';

    return showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: VSPColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VSPRadius.xl),
        ),
        title: Text(
          l10n.cancelBooking,
          style: Theme.of(dialogCtx).textTheme.titleLarge,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.cancelBookingConfirm,
              style: Theme.of(dialogCtx).textTheme.bodyMedium,
            ),
            const SizedBox(height: VSPSpacing.md),
            Text(
              refundGuidance,
              style: Theme.of(dialogCtx).textTheme.bodyMedium,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: VSPSpacing.md,
          vertical: VSPSpacing.md,
        ),
        actions: [
          _CancelDialogActions(
            context: context,
            dialogCtx: dialogCtx,
            booking: booking,
            l10n: l10n,
          ),
        ],
      ),
    );
  }
}

class _CancelDialogActions extends StatelessWidget {
  final BuildContext context;
  final BuildContext dialogCtx;
  final Booking booking;
  final AppLocalizations l10n;

  const _CancelDialogActions({
    required this.context,
    required this.dialogCtx,
    required this.booking,
    required this.l10n,
  });

  @override
  Widget build(BuildContext _) {
    return Row(
      children: [
        Expanded(
          child: PrimaryButton(
            text: l10n.keepBooking,
            height: 48,
            color: VSPColors.surfaceAlt,
            textColor: VSPColors.textPrimary,
            onPressed: () => Navigator.pop(dialogCtx),
          ),
        ),
        const SizedBox(width: VSPSpacing.md),
        Expanded(
          child: PrimaryButton(
            text: l10n.cancel,
            height: 48,
            color: VSPColors.error,
            textColor: VSPColors.background,
            onPressed: _performCancellation,
          ),
        ),
      ],
    );
  }

  Future<void> _performCancellation() async {
    final provider = Provider.of<BookingProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.cancelling),
        duration: const Duration(seconds: 1),
      ),
    );
    Navigator.pop(dialogCtx);
    final success = await provider.cancelBooking(booking.id);
    if (success) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.cancelSuccess),
          backgroundColor: VSPColors.accent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? l10n.cancelFailed),
          backgroundColor: VSPColors.error,
        ),
      );
    }
  }
}
