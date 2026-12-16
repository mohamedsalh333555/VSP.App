import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/services/logger_service.dart';
import '../../../../core/services/remote_config_service.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../data/models.dart';
import 'booking_slot_calculator.dart';
import 'booking_slot_models.dart';
import 'package:uuid/uuid.dart';
import '../../screens/payment_gateway_screen.dart';

/// Encapsulates all logic for the "Confirm Booking" action that was previously
/// inline in [BookingConfirmationScreen._handleBookingConfirmation].
///
/// Call [run] to trigger the full confirmation flow: availability re-check,
/// draft construction, payment-method routing.
class BookingConfirmationHandler {
  static String _normalizeType(String bookingType) =>
      bookingType.toLowerCase().replaceAll(' ', '').replaceAll('_', '');

  static bool isOpenJoin(String bookingType) {
    final t = _normalizeType(bookingType);
    return t == 'openjoin' || t == 'openjoinmatch';
  }

  static bool isChallenge(String bookingType) {
    final t = _normalizeType(bookingType);
    return t == 'challenge' || t == 'challengematch';
  }

  static bool isMatchup(String bookingType) {
    final t = _normalizeType(bookingType);
    return t == 'matchup' || t == 'matchups' || t == 'matchupmatch';
  }

  /// Runs the full booking-confirmation flow.
  ///
  /// [onLoadingChanged] is called with `true` before async work and `false`
  /// when finished (or on early return) so the screen can show/hide its loader.
  /// [onSlotsCleared] is called when a conflict is detected and the selection
  /// must be reset.
  static Future<void> run({
    required BuildContext context,
    required Stadium stadium,
    required String bookingType,
    required Team? opponentTeam,
    required List<String> selectedTimeSlots,
    required DateTime selectedDate,
    required List<TimeSlotItem> timeSlots,
    required bool isBallRented,
    required bool isPrivate,
    required double totalPrice,
    required int initialPlayersCount,
    required int currentPlayers,
    required String? userTeamId,
    required String? userTeamName,
    required ValueChanged<bool> onLoadingChanged,
    required VoidCallback onSlotsCleared,
  }) async {
    onLoadingChanged(true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserModel = authProvider.userModel;
    if (currentUserModel == null) {
      onLoadingChanged(false);
      return;
    }

    final nav = Navigator.of(context);
    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);
    final config = Provider.of<RemoteConfigService>(context, listen: false);
    final isOnlineEnabled = config.isFeatureEnabled('online_payment_enabled', defaultValue: true);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final verifiedDraft = bookingProvider.currentDraft;
    final initialUid = authProvider.currentUser?.uid;
    final challenge = isChallenge(bookingType);
    if (challenge &&
        (initialUid == null || userTeamId == null || opponentTeam == null ||
            verifiedDraft?.stadiumId != stadium.id ||
            verifiedDraft?.bookingType != BookingType.challenge ||
            verifiedDraft?.playerTeamId != userTeamId ||
            verifiedDraft?.opponentTeamId != opponentTeam.id ||
            (verifiedDraft?.challengeCode?.trim().isEmpty ?? true))) {
      onLoadingChanged(false);
      VSPFeedback.showInfo(context, isArabic
          ? 'ارجع واتحقق من فريقك وكود الخصم قبل الدفع.'
          : 'Go back and verify your team and opponent code before paying.');
      return;
    }

    if (!isOnlineEnabled) {
      onLoadingChanged(false);
      VSPFeedback.showError(
        context,
        isArabic
            ? 'الدفع الإلكتروني غير متاح حالياً، ولا يمكن تأكيد الحجز بدونه.'
            : 'Online payment is currently unavailable, so bookings cannot be confirmed.',
      );
      return;
    }

    // ── Pre-confirmation double-check ────────────────────────────────────────
    try {
      final currentBookings = await bookingProvider
          .getBookingsForStadium(stadium.id, selectedDate)
          .first
          .timeout(const Duration(seconds: 4));
      if (!context.mounted) return;
      if (challenge && (initialUid != authProvider.currentUser?.uid ||
          !identical(verifiedDraft, bookingProvider.currentDraft))) {
        onLoadingChanged(false);
        return;
      }

      final result = BookingSlotCalculator.reviewSelection(
        selected: selectedTimeSlots,
        schedule: timeSlots,
        stadium: stadium,
        selectedDate: selectedDate,
        existingBookings: currentBookings,
        now: DateTime.now(),
      );
      if (!result.valid || result.conflict != null) {
        HapticFeedback.vibrate();
        onSlotsCleared();
        onLoadingChanged(false);
        final locale = isArabic ? 'ar' : 'en';
        final conflict = result.conflict;
        final alternative = result.laterStart;
        final message = conflict == null
            ? (isArabic ? 'اختار فترات متتالية ومتاحة قبل المتابعة.' : 'Choose adjacent available times before continuing.')
            : (isArabic
                ? 'فترة ${AppDateFormatter.formatTime(conflict, locale)} لم تعد متاحة. لم نغيّر مدة الحجز.'
                : 'The ${AppDateFormatter.formatTime(conflict, locale)} slot is no longer available. Your duration was not changed.');
        final suggestion = alternative == null
            ? ''
            : (isArabic
                ? ' أول بداية لاحقة بنفس المدة: ${AppDateFormatter.formatTime(alternative, locale)}.'
                : ' Next later start for the same duration: ${AppDateFormatter.formatTime(alternative, locale)}.');
        VSPFeedback.showError(context, '$message$suggestion');
        return;
      }
    } catch (e, stack) {
      VSPLogger.e('Could not verify the selected booking interval', e, stack);
      if (context.mounted) {
        onLoadingChanged(false);
        VSPFeedback.showError(
          context,
          isArabic
              ? 'تعذّر التحقق من المواعيد. اختياراتك لسه زي ما هي، جرّب تاني.'
              : 'Could not check availability. Your selection is unchanged; try again.',
        );
      }
      return;
    }


    HapticFeedback.mediumImpact();

    // ── Build the booking draft ──────────────────────────────────────────────
    final sortedSlots = List<String>.from(selectedTimeSlots)
      ..sort((a, b) => BookingSlotCalculator.getSlotDateTime(
            slotKey: a,
            stadium: stadium,
            selectedDate: selectedDate,
          ).compareTo(BookingSlotCalculator.getSlotDateTime(
            slotKey: b,
            stadium: stadium,
            selectedDate: selectedDate,
          )));

    final firstSlot = sortedSlots.first;
    final startTime = BookingSlotCalculator.getSlotDateTime(
      slotKey: firstSlot,
      stadium: stadium,
      selectedDate: selectedDate,
    );
    final endTime = startTime.add(Duration(minutes: selectedTimeSlots.length * 30));

    BookingType bType;
    if (isOpenJoin(bookingType)) {
      bType = BookingType.openJoin;
    } else if (isChallenge(bookingType)) {
      bType = BookingType.challenge;
    } else if (isMatchup(bookingType)) {
      bType = BookingType.matchup;
    } else {
      bType = BookingType.personal;
    }

    final fieldCapacity = stadium.totalFieldCapacity > 0
        ? stadium.totalFieldCapacity
        : (stadium.seatsCapacity > 0 ? stadium.seatsCapacity * 2 : 10);

    final draft = BookingDraft(
      stadiumId: stadium.id,
      stadiumName: stadium.name,
      stadiumImageUrl: stadium.imageUrl,
      ownerId: stadium.ownerId,
      startTime: startTime,
      endTime: endTime,
      bookingType: bType,
      playerTeamId:
          (bType == BookingType.team || bType == BookingType.challenge) ? userTeamId : null,
      playerTeamName: (bType == BookingType.team || bType == BookingType.challenge)
          ? userTeamName
          : currentUserModel.name,
      opponentTeamId: opponentTeam?.id,
      opponentTeamName: opponentTeam?.name,
      totalPrice: totalPrice,
      paymentMethod: 'paymob',
      paymentStatus: 'pending',
      isPaid: false,
      isPrivate: isOpenJoin(bookingType) ? true : isPrivate,
      rentBall: isBallRented,
      currentPlayers: (bType == BookingType.openJoin) ? initialPlayersCount : currentPlayers,
      playersPerTeam: stadium.playersPerTeam,
      totalFieldCapacity: fieldCapacity,
      depositPaid: 0.0,
      isDepositPaid: false,
      needsDeposit: false,
      instapay: stadium.features is Map ? stadium.features['instapay'] : null,
      vodafoneCash: stadium.features is Map ? stadium.features['vodafoneCash'] : null,
      binanceId: stadium.features is Map ? stadium.features['binanceId'] : null,
      challengeCode: bookingProvider.currentDraft?.challengeCode,
      idempotencyKey: const Uuid().v4(),
    );

    onLoadingChanged(false);
    if (!context.mounted) return;

    nav.push(
      MaterialPageRoute(
        builder: (_) => PaymentGatewayScreen(
          bookingDraft: draft,
          forceFullPayment: true,
        ),
      ),
    );
  }
}
