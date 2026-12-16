import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart' as app_auth;
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/repositories/booking/booking_domain_rules.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';
import '../../screens/payment_gateway_screen.dart';

/// Card showing a pending booking that is awaiting payment confirmation or checkout completion.
class PendingBookingCard extends StatefulWidget {
  final Booking pendingBooking;
  final bool isArabic;

  const PendingBookingCard({
    super.key,
    required this.pendingBooking,
    required this.isArabic,
  });

  @override
  State<PendingBookingCard> createState() => _PendingBookingCardState();
}

class _PendingBookingCardState extends State<PendingBookingCard> {
  Booking get pendingBooking => widget.pendingBooking;
  bool get isArabic => widget.isArabic;
  bool _checking = false;
  bool _releasing = false;
  String? _releasedBookingId;

  Future<void> _confirmRelease() async {
    if (_checking || _releasing) return;
    final bookingId = pendingBooking.id;
    final ar = isArabic;
    setState(() => _releasing = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(ar ? 'تحرير الموعد؟' : 'Release this slot?'),
          content: Text(
            ar
                ? 'الحجز المؤقت هيتلغي، وممكن حد تاني يحجز نفس الموعد.'
                : 'This cancels the temporary hold. Someone else may book the same time.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(ar ? 'احتفظ بالموعد' : 'Keep slot'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(ar ? 'حرّر الموعد' : 'Release slot'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || pendingBooking.id != bookingId) {
        return;
      }
      final provider = context.read<BookingProvider>();
      final latest = await provider.getBookingById(bookingId);
      if (!mounted || pendingBooking.id != bookingId) return;
      final messenger = ScaffoldMessenger.of(context);
      if (latest == null ||
          latest.id != bookingId ||
          latest.status != BookingStatus.pending ||
          latest.effectivePaymentState != 'unpaid' ||
          latest.isPaid ||
          latest.isAwaitingPaymobConfirmation ||
          BookingDomainRules.pendingCheckoutSeconds(latest, DateTime.now()) ==
              0) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              ar
                  ? 'تعذّر تأكيد إن الموعد لسه متاح للتحرير. راجع حالة الحجز.'
                  : 'Could not confirm that the slot can still be released. Check the booking status.',
            ),
          ),
        );
        return;
      }

      final released = await provider.cancelBooking(bookingId);
      if (!mounted || pendingBooking.id != bookingId) return;
      setState(() {
        if (released) _releasedBookingId = bookingId;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            released
                ? (ar ? 'تم إلغاء الحجز المؤقت.' : 'Temporary hold cancelled.')
                : (provider.errorMessage ??
                      (ar
                          ? 'تعذّر تحرير الموعد.'
                          : 'Could not release the slot.')),
          ),
        ),
      );
      if (released) {
        final uid = context.read<app_auth.AuthProvider?>()?.currentUser?.uid;
        if (uid != null) provider.loadUserBookings(uid);
      }
    } catch (_) {
      if (mounted && pendingBooking.id == bookingId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ar
                  ? 'لم يتم تأكيد النتيجة. راجع حالة الحجز قبل تكرار المحاولة.'
                  : 'The result could not be confirmed. Check the booking status before trying again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _releasing = false);
    }
  }

  Future<void> _check({bool resume = false}) async {
    if (_checking || _releasing) return;
    final bookingId = pendingBooking.id;
    setState(() => _checking = true);
    Booking? updated;
    try {
      updated = await context.read<BookingProvider>().getBookingById(bookingId);
    } catch (_) {
      // No fresh data means no checkout attempt; the player can retry the check.
    }
    if (!mounted) return;
    setState(() => _checking = false);
    if (pendingBooking.id != bookingId) return;
    final deadlineElapsed =
        updated != null &&
        updated.status == BookingStatus.pending &&
        BookingDomainRules.pendingCheckoutSeconds(updated, DateTime.now()) == 0;
    if (resume &&
        updated != null &&
        !deadlineElapsed &&
        updated.status == BookingStatus.pending &&
        updated.effectivePaymentState == 'unpaid' &&
        !updated.isPaid &&
        !updated.isAwaitingPaymobConfirmation) {
      _resume(updated);
      return;
    }
    final (message, color) = switch (updated) {
      null => (
        isArabic
            ? 'تعذّر التحقق. حاول مرة أخرى.'
            : 'Could not check the booking. Try again.',
        VSPColors.warning,
      ),
      Booking(status: BookingStatus.confirmed || BookingStatus.upcoming) => (
        isArabic ? 'تم تأكيد موعد الحجز.' : 'Your booking time is confirmed.',
        VSPColors.accent,
      ),
      Booking(effectivePaymentState: 'fully_paid' || 'partially_paid') => (
        isArabic
            ? 'تم تسجيل دفعة، لكن الموعد غير مؤكد. لا تدفع مرة أخرى.'
            : 'A payment was recorded, but the slot is not confirmed. Do not pay again.',
        VSPColors.warning,
      ),
      Booking(isAwaitingPaymobConfirmation: true) => (
        isArabic
            ? 'الدفع قيد التحقق. ما تدفعش تاني دلوقتي.'
            : 'Payment is still being verified. Do not pay again now.',
        VSPColors.warning,
      ),
      Booking(status: BookingStatus.cancelled || BookingStatus.expired) => (
        isArabic
            ? 'الحجز لم يعد متاحًا للدفع.'
            : 'This booking is no longer available for payment.',
        VSPColors.warning,
      ),
      _ when deadlineElapsed => (
        isArabic
            ? 'انتهت مهلة استكمال الدفع. لو كنت دفعت بالفعل، راجع حالة الحجز.'
            : 'The payment window ended. If you already paid, check the booking status.',
        VSPColors.warning,
      ),
      _ => (
        isArabic
            ? 'الموعد غير مؤكد. تحقّق مرة أخرى لو كنت دفعت بالفعل.'
            : 'The booking is not confirmed. Check again if you already paid.',
        VSPColors.warning,
      ),
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  void _resume(Booking booking) {
    final draft = BookingDraft(
      stadiumId: booking.stadiumId,
      stadiumName: booking.stadiumName,
      stadiumImageUrl: booking.stadiumImageUrl,
      ownerId: booking.ownerId,
      startTime: booking.startTime,
      endTime: booking.endTime,
      bookingType: booking.bookingType,
      totalPrice: booking.totalPrice,
      depositPaid: booking.depositPaid,
      needsDeposit: booking.depositPaid > 0,
      isPaid: false,
      isPrivate: booking.isPrivate,
      rentBall: booking.rentBall,
      playerTeamId: booking.playerTeamId,
      playerTeamName: booking.playerTeamName,
      opponentTeamId: booking.opponentTeamId,
      opponentTeamName: booking.opponentTeamName,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => PaymentGatewayScreen(
          bookingDraft: draft,
          existingBookingId: booking.id,
          existingBooking: booking,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_releasedBookingId == pendingBooking.id) return const SizedBox.shrink();
    final paymentWindowEnded =
        BookingDomainRules.pendingCheckoutSeconds(
          pendingBooking,
          DateTime.now(),
        ) ==
        0;
    final status = pendingBooking.effectivePaymentState;
    final paymentRecorded =
        pendingBooking.isPaid ||
        status == 'fully_paid' ||
        status == 'partially_paid';
    final awaitingPayment = pendingBooking.isAwaitingPaymobConfirmation;
    final canShowPaymentActions =
        !paymentWindowEnded && !paymentRecorded && !awaitingPayment;
    return Container(
      margin: const EdgeInsets.only(bottom: VSPSpacing.md),
      padding: const EdgeInsets.all(VspSpace.inset),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.card),
        border: Border.all(color: VSPColors.warning, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Iconsax.timer_1_copy,
                color: VSPColors.warning,
                size: 20,
              ),
              const SizedBox(width: VSPSpacing.sm),
              Expanded(
                child: Text(
                  paymentRecorded
                      ? (isArabic ? 'تم تسجيل دفعة' : 'Payment recorded')
                      : awaitingPayment
                      ? (isArabic ? 'الدفع قيد التحقق' : 'Payment under review')
                      : paymentWindowEnded
                      ? (isArabic ? 'انتهت مهلة الدفع' : 'Payment window ended')
                      : (isArabic
                            ? 'لديك حجز معلق في انتظار السداد'
                            : 'Pending Booking Awaiting Payment'),
                  style: const TextStyle(
                    color: VSPColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: VspTypeSize.body,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.tight),
          Text(
            paymentRecorded
                ? (isArabic
                      ? 'راجع حالة الموعد من غير ما تدفع مرة تانية.'
                      : 'Check the booking status without paying again.')
                : awaitingPayment
                ? (isArabic
                      ? 'لسه بنتحقق من نتيجة الدفع. تابع حالة الحجز من غير ما تعيد الدفع.'
                      : 'We are checking the result. Check your booking status without paying again.')
                : paymentWindowEnded
                ? (isArabic
                      ? 'لو كنت دفعت، راجع حالة الحجز قبل أي محاولة جديدة.'
                      : 'If you already paid, check the booking status before trying again.')
                : (isArabic
                      ? 'الحجز لملعب "${pendingBooking.stadiumName}" مثبت لك مؤقتاً. يمكنك الاستعلام عن الدفع أو استكماله الآن.'
                      : 'Booking held for "${pendingBooking.stadiumName}". Verify status or complete checkout now.'),
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.label,
              height: 1.4,
            ),
          ),
          const SizedBox(height: VSPSpacing.md),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _checking || _releasing ? null : () => _check(),
                  icon: const Icon(
                    Iconsax.refresh_copy,
                    size: 14,
                    color: Colors.white,
                  ),
                  label: Text(
                    isArabic ? 'استعلم ' : 'Check Status ',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: VspTypeSize.label,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VSPColors.surfaceAlt,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(VSPRadius.chip),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: VSPSpacing.sm),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _checking || _releasing || !canShowPaymentActions
                      ? null
                      : () => _check(resume: true),
                  icon: const Icon(
                    Iconsax.card_copy,
                    size: 14,
                    color: Colors.black,
                  ),
                  label: Text(
                    isArabic ? 'استكمل الدفع ' : 'Resume Checkout ',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: VspTypeSize.label,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VSPColors.accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(VSPRadius.chip),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (canShowPaymentActions)
            TextButton(
              onPressed: _checking || _releasing ? null : _confirmRelease,
              child: Text(isArabic ? 'تحرير الموعد' : 'Release slot'),
            ),
        ],
      ),
    );
  }
}
