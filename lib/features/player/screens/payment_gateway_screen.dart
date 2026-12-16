import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/booking_provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../data/models.dart';
import '../../../core/repositories/booking/booking_domain_rules.dart';
import '../services/payment_checkout_coordinator.dart';
import '../services/payment_checkout_service.dart';
import '../../../core/services/paymob_service.dart';
import '../widgets/payment/payment_breakdown_card.dart';
import '../widgets/payment/payment_cancel_dialog.dart';
import '../widgets/payment/payment_countdown_header.dart';
import '../widgets/payment/payment_security_footer.dart';
import 'booking_success_screen.dart';
import 'paymob_web_view_screen.dart';
import 'player_home_screen.dart';
import '../widgets/payment/payment_verification_modal.dart';
import '../../../shared/widgets/vsp_back_button.dart';

typedef CheckoutFeePolicyLoader = Future<PaymobFeePolicy?> Function();

/// Secure checkout and payment gateway screen for pitches and tournament entries.
/// Manages atomic slot locks, Paymob webview checkout flow, and realtime webhook status updates.
class PaymentGatewayScreen extends StatefulWidget {
  final BookingDraft bookingDraft;
  final bool forceFullPayment;
  final bool isTournamentPayment;
  final String? existingBookingId;
  final Booking? existingBooking;

  const PaymentGatewayScreen({
    super.key,
    required this.bookingDraft,
    this.forceFullPayment = false,
    this.isTournamentPayment = false,
    this.existingBookingId,
    this.existingBooking,
  });

  @override
  State<PaymentGatewayScreen> createState() => _PaymentGatewayScreenState();
}

class _PaymentGatewayScreenState extends State<PaymentGatewayScreen> {
  final PaymentCheckoutCoordinator _coordinator = PaymentCheckoutCoordinator();
  bool _isLoading = false;
  bool _isAwaitingWebhook = false;
  Booking? _booking;
  /// [H-08]: Uses canonical pending expiry policy from BookingDomainRules.
  /// Client-side countdown only — server is the authoritative enforcer.
  int _remainingSeconds = BookingDomainRules.kPendingPaymentWindowMinutes * 60;
  bool _paymentCompleted = false;
  bool _ordinaryPaymentFailed = false;
  bool _isVerificationModalShowing = false;
  DialogRoute<void>? _verificationModalRoute;
  final String _selectedMethod = 'card';
  PaymobFeePolicy? _feePolicy;
  late Future<PaymobFeePolicy?> _feePolicyFuture;

  @override
  void initState() {
    super.initState();
    if (widget.isTournamentPayment) _startCountdownTimer();
    _loadFeePolicy();
    _createPendingBooking();
  }

  Future<void> _loadFeePolicy() async {
    final loadPolicy = context.read<CheckoutFeePolicyLoader?>() ?? PaymobService.fetchFeePolicy;
    final request = Future<PaymobFeePolicy?>.sync(loadPolicy);
    setState(() {
      _feePolicyFuture = request;
      _feePolicy = null;
    });
    try {
      final policy = await request;
      if (mounted && identical(_feePolicyFuture, request)) {
        setState(() => _feePolicy = policy);
      }
    } catch (_) {
      // The breakdown displays the shared request error and retry action.
    }
  }

  bool get _ordinaryHoldExpired {
    final booking = _booking;
    return !widget.isTournamentPayment &&
        booking != null &&
        booking.status == BookingStatus.pending &&
        BookingDomainRules.pendingCheckoutSeconds(booking, DateTime.now()) == 0;
  }

  bool get _canStartCheckout {
    if (widget.isTournamentPayment) return true;
    final booking = _booking;
    return booking != null &&
        booking.status == BookingStatus.pending &&
        !booking.isPaid &&
        !booking.isAwaitingPaymobConfirmation &&
        !_ordinaryPaymentFailed &&
        booking.effectivePaymentState == 'unpaid' &&
        !_ordinaryHoldExpired;
  }

  void _startCountdownTimer() {
    final booking = _booking;
    final int Function()? readRemaining = !widget.isTournamentPayment && booking != null
        ? () => BookingDomainRules.pendingCheckoutSeconds(booking, DateTime.now())
        : null;
    if (readRemaining != null) {
      setState(() => _remainingSeconds = readRemaining());
    }
    _coordinator.startCountdownTimer(
      initialSeconds: _remainingSeconds,
      secondsUntilDeadline: readRemaining,
      onTick: (remaining) {
        if (mounted) setState(() => _remainingSeconds = remaining);
      },
      onExpired: () async {
        // The server alone expires an ordinary hold. Do not cancel the
        // booking (or say the slot is free) based on the device clock.
        if (!widget.isTournamentPayment) return;
        if (!_paymentCompleted && _booking != null && mounted) {
          await _coordinator.releaseBookingSafely(
            isTournamentPayment: true,
            booking: _booking,
            paymentOrderReference: widget.existingBookingId,
          );
          if (mounted) {
            final isArabic = Localizations.localeOf(context).languageCode == 'ar';
            VSPFeedback.showError(
              context,
              isArabic ? 'الموعد متاح للحجز مجددًا إذا لم يحجزه آخر.' : 'Slot released. Book again if available.',
            );
            Navigator.pop(context);
          }
        }
      },
    );
  }

  @override
  void dispose() {
    _closeVerificationModalIfShowing(afterFrame: true);
    _coordinator.dispose();
    super.dispose();
  }

  /// Creates booking in pending state or resumes existing booking
  Future<void> _createPendingBooking() async {
    if (!mounted) return;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);
    final userId = authProvider.currentUser?.uid;

    setState(() => _isLoading = true);

    try {
      final booking = await _coordinator.resolveInitialBooking(
        isTournamentPayment: widget.isTournamentPayment,
        existingBooking: widget.existingBooking,
        existingBookingId: widget.existingBookingId,
        userId: userId,
        bookingDraft: widget.bookingDraft,
        fetchBookingById: bookingProvider.getBookingById,
        createBooking: bookingProvider.createBooking,
      );

      if (!mounted) return;
      setState(() {
        _booking = booking;
        _isLoading = false;
      });
      if (booking != null) {
        if (!widget.isTournamentPayment) _startCountdownTimer();
        _initBookingRealtimeListener(booking.id);
        if (!widget.isTournamentPayment && booking.isAwaitingPaymobConfirmation) {
          final isArabic = Localizations.localeOf(context).languageCode == 'ar';
          _watchOrdinaryPayment(isArabic);
        }
      } else if (!widget.isTournamentPayment) {
        final isArabic = Localizations.localeOf(context).languageCode == 'ar';
        final reason = bookingProvider.errorMessage;
        final errorMsg = switch (reason) {
          'CHALLENGE_SELECTION_CHANGED' => isArabic
              ? 'ارجع واتحقق من فريقك وكود الخصم قبل الدفع.'
              : 'Go back and verify your team and opponent code before paying.',
          'CHALLENGE_SELECTION_UNAVAILABLE' => isArabic
              ? 'حجز التحدي مش متاح دلوقتي. ما تمش أي دفع.'
              : 'Challenge booking is unavailable right now. No payment was made.',
          _ => reason ?? (isArabic
              ? 'تعذر إنشاء الحجز في قاعدة البيانات'
              : 'Failed to create booking in database'),
        };
        VSPFeedback.showError(context, errorMsg);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        final isArabic = Localizations.localeOf(context).languageCode == 'ar';
        VSPFeedback.showError(
          context,
          isArabic ? 'تعذر بدء عملية الحجز: $e' : 'Failed to initialize booking: $e',
        );
        Navigator.pop(context);
      }
    }
  }

  void _initBookingRealtimeListener(String bookingId) {
    _coordinator.listenToBookingStatus(
      bookingId: bookingId,
      onStatusUpdated: (bookingData) async {
        final status = bookingData['status'] as String?;
        final paymentStatus = bookingData['payment_status'] as String?;

        if (!mounted || _paymentCompleted) return;
        if (status == 'cancelled' && paymentStatus == 'failed' &&
            !widget.isTournamentPayment && _isAwaitingWebhook) {
          _handleOrdinaryPaymentFailure();
          return;
        }
        if (!PaymentCheckoutService.isPaymentConfirmed(status: status, paymentStatus: paymentStatus)) {
          return;
        }
        final bookingProvider = context.read<BookingProvider>();
        final updatedBooking = await bookingProvider.getBookingById(bookingId);
        if (updatedBooking != null && mounted && !_paymentCompleted &&
            PaymentCheckoutService.isPaymentConfirmed(
              status: updatedBooking.status.toDbValue(),
              paymentStatus: updatedBooking.paymentStatus,
            )) {
          _showBookingSuccess(updatedBooking);
        }
      },
      onError: (err) => debugPrint('Real-time listener error: $err'),
    );
  }

  void _startFallbackPollingTimer(String bookingId) {
    _coordinator.startFallbackPolling(
      bookingId: bookingId,
      fetchBooking: (id) => Provider.of<BookingProvider>(context, listen: false).getBookingById(id),
      onConfirmed: _showBookingSuccess,
      onFailed: (_) => _handleOrdinaryPaymentFailure(),
    );
  }

  void _showBookingSuccess(Booking booking) {
    if (!mounted || _paymentCompleted) return;
    _paymentCompleted = true;
    _coordinator.cancelAllTimers();
    _closeVerificationModalIfShowing();
    HapticFeedback.heavyImpact();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => BookingSuccessScreen(booking: booking)),
    );
  }

  void _handleOrdinaryPaymentFailure() {
    if (!mounted || _paymentCompleted || _ordinaryPaymentFailed) return;
    _coordinator.cancelAllTimers();
    _closeVerificationModalIfShowing();
    setState(() {
      _ordinaryPaymentFailed = true;
      _isAwaitingWebhook = false;
      _isLoading = false;
    });
  }

  void _watchOrdinaryPayment(bool isArabic) {
    final booking = _booking;
    if (!mounted || _paymentCompleted || _ordinaryPaymentFailed || booking == null) return;
    _coordinator.cancelCountdownTimer();
    _coordinator.cancelWebhookTimeout();
    setState(() {
      _isAwaitingWebhook = true;
      _isLoading = true;
    });
    // Closing the gateway does not tell us whether funds were collected.
    _showVerificationModal(booking.id, isArabic);
    _startFallbackPollingTimer(booking.id);
  }

  Future<void> _startPaymobCheckout() async {
    if (!_canStartCheckout || _isLoading || _isAwaitingWebhook) return;
    if (_feePolicy == null) {
      await _loadFeePolicy();
      if (_feePolicy == null) {
        if (mounted) {
          final isArabic = Localizations.localeOf(context).languageCode == 'ar';
          VSPFeedback.showError(
            context,
            isArabic
                ? 'تعذر التحقق من سياسة الرسوم المعتمدة. أعد المحاولة.'
                : 'Unable to verify fee policy. Please retry.',
          );
        }
        return;
      }
    }
    if (!mounted || !_canStartCheckout || _isLoading || _isAwaitingWebhook) return;
    setState(() {
      _isLoading = true;
      _isAwaitingWebhook = true;
    });

    _coordinator.startWebhookTimeout(
      timeout: const Duration(minutes: 5),
      onTimeout: () {
        if (mounted && _isAwaitingWebhook && !_paymentCompleted) {
          if (_isVerificationModalShowing) {
            debugPrint('Webhook timeout elapsed but verification modal is still showing.');
            return;
          }
          setState(() {
            _isAwaitingWebhook = false;
            _isLoading = false;
          });
        }
      },
    );

    if (!mounted) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentUser;
    final userName = auth.userModel?.name ?? 'Player';
    final userPhone = auth.userModel?.phone ?? '';
    final userEmail = user?.email ?? 'player@vsp.app';

    const isFullPayment = true;

    final paymobUrl = await PaymentCheckoutService.requestPaymobCheckoutUrl(
      draft: widget.bookingDraft,
      selectedMethod: _selectedMethod,
      isTournamentPayment: widget.isTournamentPayment,
      bookingId: _booking?.id ?? widget.existingBookingId,
      userEmail: userEmail,
      userName: userName,
      userPhone: userPhone,
      isFullPayment: isFullPayment,
    );

    final isArabic = mounted ? Localizations.localeOf(context).languageCode == 'ar' : true;

    if (paymobUrl != null && paymobUrl.isNotEmpty) {
      try {
        if (!mounted) return;
        _coordinator.cancelCountdownTimer();
        final isPaidSuccess = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => PaymobWebViewScreen(
              initialUrl: paymobUrl,
              title: isArabic ? 'بوابة الدفع الإلكتروني' : 'Secure Online Payment',
              bookingId: _booking?.id,
            ),
          ),
        );

        if (!mounted || _paymentCompleted) return;
        if (!widget.isTournamentPayment) {
          _watchOrdinaryPayment(isArabic);
          return;
        }
        if (isPaidSuccess == true) {
          if (widget.isTournamentPayment) {
            final orderReference = widget.existingBookingId;
            if (orderReference == null || orderReference.isEmpty) {
              if (mounted) {
                setState(() {
                  _isAwaitingWebhook = false;
                  _isLoading = false;
                });
                VSPFeedback.showError(context, isArabic ? 'مرجع الدفع غير متاح.' : 'Payment reference is missing.');
              }
              return;
            }

            // Never trust the Paymob WebView/browser result as proof of payment.
            // The server-side order status is the financial source of truth.
            _coordinator.startTournamentOrderPolling(
              orderReference: orderReference,
              fetchStatus: (ref) async {
                if (ref.startsWith('STRONGEST_')) {
                  final res = await Supabase.instance.client
                      .from('strongest_team_orders')
                      .select('payment_status')
                      .eq('order_reference', ref)
                      .maybeSingle();
                  return {
                    'success': true,
                    'payment_status': res?['payment_status']?.toString() ?? 'pending',
                  };
                }
                final res = await Supabase.instance.client
                    .from('tournament_orders')
                    .select('payment_status')
                    .eq('order_reference', ref)
                    .maybeSingle();
                final status = res?['payment_status']?.toString() ?? 'pending';
                return {
                  'success': true,
                  'payment_status': status,
                };
              },
              onPaid: (_) {
                if (!mounted || _paymentCompleted) return;
                _paymentCompleted = true;
                _coordinator.cancelAllTimers();
                Navigator.pop(context, true);
              },
            );
            _coordinator.startWebhookTimeout(
              timeout: const Duration(seconds: 90),
              onTimeout: () {
                if (!mounted || _paymentCompleted) return;
                _coordinator.cancelAllTimers();
                setState(() {
                  _isAwaitingWebhook = false;
                  _isLoading = false;
                });
                VSPFeedback.showInfo(
                  context,
                  isArabic
                      ? 'الدفع ما زال قيد التحقق. لا تعيد الدفع الآن؛ سيتم اعتماد العملية بعد وصول تأكيد الخادم.'
                      : 'Payment is still being verified. Do not pay again; the registration will complete after server confirmation.',
                );
              },
            );
            return;
          }

        } else if (mounted && !_paymentCompleted) {
          _startCountdownTimer();
          setState(() {
            _isAwaitingWebhook = false;
            _isLoading = false;
          });
          VSPFeedback.showError(
            context,
            isArabic
                ? 'لم تكتمل عملية الدفع. يمكنك إعادة المحاولة في أي وقت.'
                : 'Payment was not completed. You can try again anytime.',
          );
        }
      } catch (e) {
        debugPrint('Paymob Launch notice: $e');
        if (mounted && !widget.isTournamentPayment && !_paymentCompleted) {
          _watchOrdinaryPayment(isArabic);
          return;
        }
        if (mounted) {
          if (!_paymentCompleted) _startCountdownTimer();
          setState(() {
            _isAwaitingWebhook = false;
            _isLoading = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          _isAwaitingWebhook = false;
          _isLoading = false;
        });
        final l10n = AppLocalizations.of(context);
        VSPFeedback.showError(
          context,
          l10n?.paymentGatewayUnavailable ??
              (isArabic
                  ? 'عذراً، تعذر الاتصال ببوابة الدفع حالياً. يرجى المحاولة مرة أخرى لاحقاً.'
                  : 'Failed to connect to payment gateway. Please try again later.'),
        );
      }
    }
  }

  Future<void> _onCancelAndReleaseBooking(BuildContext dialogCtx) async {
    await _coordinator.releaseBookingSafely(
      isTournamentPayment: widget.isTournamentPayment,
      booking: _booking,
      paymentOrderReference: widget.isTournamentPayment ? widget.existingBookingId : null,
    );
    if (!widget.isTournamentPayment && mounted) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.uid;
      if (userId != null && mounted) {
        Provider.of<BookingProvider>(context, listen: false).loadUserBookings(userId);
      }
    }

    if (dialogCtx.mounted) Navigator.pop(dialogCtx, true);
  }

  Future<bool?> _confirmCancel(BuildContext context, bool isChampionship, bool isArabic) {
    return PaymentCancelDialog.show(
      context: context,
      isChampionship: isChampionship,
      isArabic: isArabic,
      onConfirmCancel: _onCancelAndReleaseBooking,
    );
  }

  void _showVerificationModal(String bookingId, bool isArabic) {
    if (_isVerificationModalShowing || !mounted) return;
    _isVerificationModalShowing = true;
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (_) => PaymentVerificationModal(
        bookingId: bookingId,
        isArabic: isArabic,
        onGoToBookings: () {
          if (!mounted) return;
          _closeVerificationModalIfShowing();
          _paymentCompleted = true;
          _coordinator.cancelCountdownTimer();
          Navigator.of(context).popUntil((route) => route.isFirst);
          playerHomeScreenKey.currentState?.switchToTab(3);
        },
      ),
    );
    _verificationModalRoute = route;
    navigator.push(route).whenComplete(() {
      if (identical(_verificationModalRoute, route)) {
        _verificationModalRoute = null;
        _isVerificationModalShowing = false;
      }
    });
  }

  void _closeVerificationModalIfShowing({bool afterFrame = false}) {
    final route = _verificationModalRoute;
    _verificationModalRoute = null;
    _isVerificationModalShowing = false;
    if (route == null) return;
    void removeExactRoute() {
      final navigator = route.navigator;
      if (navigator != null && navigator.mounted && route.isActive) {
        navigator.removeRoute(route);
      }
    }
    if (afterFrame) {
      WidgetsBinding.instance.addPostFrameCallback((_) => removeExactRoute());
    } else {
      removeExactRoute();
    }
  }

  AppBar _buildAppBar(BuildContext context, AppLocalizations l10n, bool isArabic, bool isChampionship) {
    return AppBar(
      backgroundColor: VSPColors.background,
      elevation: 0,
      leading: VSPBackButton(
        onTap: () async {
          if (_ordinaryHoldExpired || _ordinaryPaymentFailed ||
              (!widget.isTournamentPayment && _isAwaitingWebhook)) {
            Navigator.pop(context);
            return;
          }
          final cancel = await _confirmCancel(context, isChampionship, isArabic);
          if (cancel == true && context.mounted) Navigator.pop(context);
        },
      ),
      centerTitle: true,
      title: Text(
        isChampionship
            ? (isArabic
                ? (widget.bookingDraft.stadiumName.contains('دوري:') ? 'تأكيد اشتراك الدوري' : 'تأكيد اشتراك البطولة')
                : (widget.bookingDraft.stadiumName.contains('دوري:') ? 'League Payment' : 'Championship Payment'))
            : l10n.confirmBooking,
        style: Theme.of(context).textTheme.displaySmall,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isChampionship = widget.bookingDraft.stadiumName.contains('بطولة:') || widget.bookingDraft.stadiumName.contains('دوري:');
    final amountToPay = widget.bookingDraft.totalPrice;
    final double? totalWithFees = _feePolicy?.total(amountToPay);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_ordinaryHoldExpired || _ordinaryPaymentFailed ||
              (!widget.isTournamentPayment && _isAwaitingWebhook)) {
          Navigator.pop(context);
          return;
        }
        final cancel = await _confirmCancel(context, isChampionship, isArabic);
        if (cancel == true && context.mounted) Navigator.pop(context);
      },
      child: VSPScaffold(
        backgroundColor: VSPColors.background,
        appBar: _buildAppBar(context, l10n, isArabic, isChampionship),
        body: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    PaymentCountdownHeader(
                      remainingSeconds: _remainingSeconds,
                      showCountdown: widget.isTournamentPayment || _booking != null,
                      amountToPay: amountToPay,
                      totalAmountWithFees: totalWithFees,
                      isChampionship: isChampionship,
                      hasDeposit: false,
                      currency: l10n.egCurrency,
                      isArabic: isArabic,
                    ),
                    const SizedBox(height: VSPSpacing.lg),
                    PaymentBreakdownCard(
                      bookingDraft: widget.bookingDraft,
                      isChampionship: isChampionship,
                      hasDeposit: false,
                      amountToPay: amountToPay,
                      isArabic: isArabic,
                      policyFuture: _feePolicyFuture,
                      onRetry: _loadFeePolicy,
                    ),
                    const SizedBox(height: VSPSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: VSPSpacing.lg,
                        vertical: VSPSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: VSPColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(VSPRadius.card),
                        border: Border.all(color: VSPColors.divider),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Iconsax.card_copy,
                            color: VSPColors.accent,
                            size: 20,
                          ),
                          const SizedBox(width: VSPSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic ? 'طريقة الدفع' : 'Payment method',
                                  style: const TextStyle(
                                    color: VSPColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: VspTypeSize.bodySmall,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  isArabic
                                      ? 'اختر وسيلة الدفع داخل Paymob.'
                                      : 'Choose a payment method in Paymob.',
                                  style: const TextStyle(
                                    color: VSPColors.textSecondary,
                                    fontSize: VspTypeSize.label,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: VSPSpacing.lg),
                    if (_ordinaryPaymentFailed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: VSPSpacing.md),
                        child: Text(
                          isArabic
                              ? 'الخادم أكد إن الدفع ما تمّش. تقدر تختار موعد متاح من جديد.'
                              : 'The server confirmed that payment did not complete. Choose an available slot to book again.',
                          style: const TextStyle(color: VSPColors.warning),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    if (_ordinaryHoldExpired)
                      Padding(
                        padding: const EdgeInsets.only(bottom: VSPSpacing.md),
                        child: Text(
                          isArabic
                              ? 'انتهت مهلة استكمال الدفع. لو كنت دفعت، راجع حالة الحجز.'
                              : 'The payment window ended. If you already paid, check the booking status.',
                          style: const TextStyle(color: VSPColors.warning),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    PaymentSecurityFooter(
                      isLoading: _isLoading,
                      isAwaitingWebhook: _isAwaitingWebhook,
                      isArabic: isArabic,
                      canProceed: _canStartCheckout,
                      totalAmount: totalWithFees,
                      onProceed: _startPaymobCheckout,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
