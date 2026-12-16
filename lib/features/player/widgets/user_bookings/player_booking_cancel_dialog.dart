import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/providers/booking_provider.dart';
import '../../../../core/repositories/booking/booking_cancellation_preview.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';

class PlayerBookingCancelDialog {
  const PlayerBookingCancelDialog._();
  static final _inFlight = <String>{};

  static Future<void> show(BuildContext context, Booking booking) async {
    if (!_inFlight.add(booking.id)) return;
    try {
      await _show(context, booking);
    } finally {
      _inFlight.remove(booking.id);
    }
  }

  static Future<void> _show(BuildContext context, Booking booking) async {
    final l10n = AppLocalizations.of(context)!;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final provider = context.read<BookingProvider>();
    final previewFuture = Future<BookingCancellationPreview>.sync(
      () => provider.previewPlayerCancellation(booking.id),
    ).onError((_, _) => BookingCancellationPreview.unavailable);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => FutureBuilder<BookingCancellationPreview>(
        future: previewFuture,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          final preview =
              snapshot.data ?? BookingCancellationPreview.unavailable;
          final mayContinue =
              !loading &&
              (preview.eligibility == CancellationEligibility.eligible ||
                  preview.eligibility == CancellationEligibility.unavailable);
          return AlertDialog(
            scrollable: true,
            title: Text(l10n.cancelBooking),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mayContinue) ...[
                  Text(l10n.cancelBookingConfirm),
                  const SizedBox(height: VSPSpacing.md),
                ],
                if (loading)
                  Text(
                    ar
                        ? 'بنتحقق من الإلغاء والاسترداد…'
                        : 'Checking cancellation and refund…',
                  )
                else
                  ..._previewDetails(dialogCtx, preview, ar),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx, false),
                child: Text(
                  loading || mayContinue ? l10n.keepBooking : l10n.close,
                ),
              ),
              if (mayContinue)
                PrimaryButton(
                  text: l10n.cancel,
                  color: VSPColors.error,
                  textColor: VSPColors.background,
                  onPressed: () => Navigator.pop(dialogCtx, true),
                ),
            ],
          );
        },
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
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
  }

  static List<Widget> _previewDetails(
    BuildContext context,
    BookingCancellationPreview preview,
    bool ar,
  ) {
    final state = preview.eligibility;
    if (state != CancellationEligibility.eligible) {
      return [
        Text(switch (state) {
          CancellationEligibility.outsideWindow =>
            ar
                ? 'فترة إلغاء الحجز انتهت.'
                : 'The cancellation window has ended.',
          CancellationEligibility.cancelled =>
            ar
                ? 'الحجز ملغي بالفعل.'
                : 'This booking has already been cancelled.',
          CancellationEligibility.completed =>
            ar
                ? 'الحجز مكتمل ومينفعش تلغيه.'
                : 'A completed booking cannot be cancelled.',
          CancellationEligibility.ownerManaged =>
            ar
                ? 'الحجز ده بيتلغي مع الملعب.'
                : 'Contact the venue to cancel this booking.',
          _ =>
            ar
                ? 'مش قادرين نعرض تقدير الاسترداد دلوقتي. قرار الإلغاء والاسترداد حسب السياسة، ومفيش مبلغ مضمون.'
                : 'A refund estimate is unavailable. The policy still applies; no refund amount is guaranteed.',
        }),
      ];
    }
    final minor = preview.estimatedRefundMinor;
    final amount = minor != null && minor > 0
        ? VSPFinancialFormatter.formatCurrency(
            minor / 100,
            isArabic: ar,
            decimals: 2,
          )
        : null;
    final refund = switch ((preview.refundKind, amount)) {
      (CancellationRefundKind.cashAtVenue, final String value) =>
        ar
            ? 'تقدير الاسترداد من الملعب: $value.'
            : 'Estimated refund through the venue: $value.',
      (CancellationRefundKind.gatewayPrincipal, final String value) =>
        ar
            ? 'تقدير الاسترداد لطريقة الدفع الأصلية: $value.'
            : 'Estimated refund to your original payment method: $value.',
      (CancellationRefundKind.none, _) =>
        ar
            ? 'مفيش مبلغ مسجّل للاسترداد.'
            : 'There is no recorded amount to refund.',
      _ =>
        ar
            ? 'مبلغ الاسترداد محتاج مراجعة؛ مفيش مبلغ مؤكد دلوقتي.'
            : 'The refund amount needs review. No amount is confirmed yet.',
    };
    final until = preview.cairoDeadline;
    String? formatMinor(int? minor) => minor != null && minor > 0
        ? VSPFinancialFormatter.formatCurrency(
            minor / 100,
            isArabic: ar,
            decimals: 2,
          )
        : null;
    final paid = formatMinor(preview.confirmedPaidMinor);
    final notRefunded = formatMinor(preview.notRefundedMinor);
    final material = MaterialLocalizations.of(context);
    return [
      if (until != null) ...[
        Text(
          ar
              ? 'آخر موعد للإلغاء: ${material.formatMediumDate(until)}، ${material.formatTimeOfDay(TimeOfDay.fromDateTime(until))} بتوقيت القاهرة.'
              : 'Cancel by ${material.formatMediumDate(until)}, ${material.formatTimeOfDay(TimeOfDay.fromDateTime(until))} Cairo time.',
        ),
        const SizedBox(height: VSPSpacing.xs),
      ],
      if (paid != null)
        Text(ar ? 'المبلغ المدفوع: $paid.' : 'Amount paid: $paid.'),
      if (notRefunded != null)
        Text(
          ar
              ? 'الفرق غير المسترد: $notRefunded.'
              : 'Difference not refunded: $notRefunded.',
        ),
      Text(refund),
    ];
  }
}
