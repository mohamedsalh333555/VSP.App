import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/booking_provider.dart';
import '../../../core/repositories/owner_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/vsp_manual_booking_clock.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../data/models.dart';
import '../../../shared/widgets/primary_button.dart';
import 'quick_booking/quick_booking_customer_fields.dart';
import 'quick_booking/quick_booking_duration_section.dart';
import 'quick_booking/quick_booking_payment_section.dart';
import 'quick_booking/quick_booking_receipt_sheet.dart';

class QuickPhoneBookingDraft {
  final String ownerId;
  final String customer;
  final String phone;
  final String paid;
  final int minutes;
  const QuickPhoneBookingDraft(this.ownerId, this.customer, this.phone, this.paid, this.minutes);
}

class QuickPhoneBookingModal extends StatefulWidget {
  final Stadium stadium;
  final DateTime date;
  final String slotTime; // e.g. "08:00 PM - 09:00 PM"
  final DateTime startTime;
  final DateTime endTime;
  final double defaultPrice;
  final int maxAvailableMinutes;
  final String nextObstacleType; // 'break', 'booking', 'closing', 'none'
  final DateTime? nextObstacleTime;
  final QuickPhoneBookingDraft? initialDraft;
  final ValueChanged<QuickPhoneBookingDraft>? onChooseAnotherSlot;
  final BuildContext? receiptContext;

  const QuickPhoneBookingModal({
    super.key,
    required this.stadium,
    required this.date,
    required this.slotTime,
    required this.startTime,
    required this.endTime,
    required this.defaultPrice,
    this.maxAvailableMinutes = 240,
    this.nextObstacleType = 'none',
    this.nextObstacleTime,
    this.initialDraft,
    this.onChooseAnotherSlot,
    this.receiptContext,
  });

  static Future<bool?> show(
    BuildContext context, {
    required Stadium stadium,
    required DateTime date,
    required String slotTime,
    required DateTime startTime,
    required DateTime endTime,
    required double defaultPrice,
    int maxAvailableMinutes = 240,
    String nextObstacleType = 'none',
    DateTime? nextObstacleTime,
    QuickPhoneBookingDraft? initialDraft,
    ValueChanged<QuickPhoneBookingDraft>? onChooseAnotherSlot,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickPhoneBookingModal(
        stadium: stadium,
        date: date,
        slotTime: slotTime,
        startTime: startTime,
        endTime: endTime,
        defaultPrice: defaultPrice,
        maxAvailableMinutes: maxAvailableMinutes,
        nextObstacleType: nextObstacleType,
        nextObstacleTime: nextObstacleTime,
        initialDraft: initialDraft,
        onChooseAnotherSlot: onChooseAnotherSlot,
        receiptContext: context,
      ),
    );
  }

  @override
  State<QuickPhoneBookingModal> createState() => _QuickPhoneBookingModalState();
}

class _QuickPhoneBookingModalState extends State<QuickPhoneBookingModal> {
  final _customerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _paidAmountController = TextEditingController(text: '0');

  int _selectedDurationMinutes = 60;
  bool _isSaving = false;
  bool _mustRecheck = false;
  String? _slotIssue;
  String? _draftOwner;

  List<int> get _availableDurations {
    final allStandard = [60, 90, 120, 150, 180, 240];
    if (widget.maxAvailableMinutes < 60) {
      return [widget.maxAvailableMinutes];
    }
    final list = allStandard.where((mins) => mins <= widget.maxAvailableMinutes).toList();
    if (!list.contains(widget.maxAvailableMinutes) && widget.maxAvailableMinutes > 0 && widget.maxAvailableMinutes <= 360) {
      list.add(widget.maxAvailableMinutes);
      list.sort();
    }
    return list.isNotEmpty ? list : [60];
  }

  @override
  void initState() {
    super.initState();
    _draftOwner = context.read<AuthProvider?>()?.currentUser?.id;
    final available = _availableDurations;
    final previous = widget.initialDraft;
    final draft = previous != null && previous.ownerId == _draftOwner ? previous : null;
    final initialDuration = widget.endTime.difference(widget.startTime).inMinutes;
    if (draft != null) {
      _customerNameController.text = draft.customer;
      _phoneController.text = draft.phone;
      _paidAmountController.text = draft.paid;
    }
    if (draft != null && available.contains(draft.minutes)) {
      _selectedDurationMinutes = draft.minutes;
    } else if (available.contains(initialDuration)) {
      _selectedDurationMinutes = initialDuration;
    } else {
      _selectedDurationMinutes = available.contains(60) ? 60 : available.first;
    }
    _paidAmountController.addListener(_onPaidAmountChanged);
  }

  void _onPaidAmountChanged() {
    if (mounted) setState(() {});
  }

  DateTime get _effectiveEndTime => widget.startTime.add(Duration(minutes: _selectedDurationMinutes));
  double get _totalPrice => (widget.defaultPrice * (_selectedDurationMinutes / 60.0));

  double get _currentPaidAmount {
    final text = _paidAmountController.text.trim();
    if (text.isEmpty) return 0.0;
    return double.tryParse(text) ?? 0.0;
  }

  bool get _isFullyPaid => _currentPaidAmount >= _totalPrice && _totalPrice > 0;
  bool get _isPartiallyPaid => _currentPaidAmount > 0 && !_isFullyPaid;
  double get _remainingBalance => (_totalPrice - _currentPaidAmount).clamp(0.0, _totalPrice);

  @override
  void dispose() {
    _paidAmountController.removeListener(_onPaidAmountChanged);
    _customerNameController.dispose();
    _phoneController.dispose();
    _paidAmountController.dispose();
    super.dispose();
  }

  void _setPaidAmount(double amount) {
    HapticFeedback.selectionClick();
    _paidAmountController.text = amount == amount.toInt() ? '${amount.toInt()}' : '$amount';
  }

  Future<void> _handleQuickBooking() async {
    if (_isSaving || _mustRecheck) return;

    final customerName = _customerNameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    if (customerName.isEmpty) {
      HapticFeedback.vibrate();
      VSPFeedback.showError(context, isAr ? 'يرجى إدخال اسم العميل أو الكابتن' : 'Please enter customer or captain name');
      return;
    }

    if (_selectedDurationMinutes > widget.maxAvailableMinutes) {
      HapticFeedback.vibrate();
      VSPFeedback.showError(
        context,
        isAr ? 'المدة المختارة تتجاوز الوقت المتاح قبل فترة الراحة أو الحجز التالي' : 'Selected duration exceeds available consecutive time',
      );
      return;
    }

    final paidAmount = _currentPaidAmount;
    final totalPrice = _totalPrice;

    if (!paidAmount.isFinite || paidAmount < 0 || !totalPrice.isFinite || paidAmount > totalPrice) {
      HapticFeedback.vibrate();
      VSPFeedback.showError(
        context,
        isAr
            ? 'المبلغ المقبوض (${paidAmount.toInt()} ج.م) لا يمكن أن يتجاوز إجمالي سعر الحجز (${totalPrice.toInt()} ج.م)'
            : 'Collected amount cannot exceed total booking price',
      );
      return;
    }

    if (rawPhone.isNotEmpty) {
      final digitsOnly = rawPhone.replaceAll(RegExp(r'\D'), '');
      if (digitsOnly.length < 10) {
        HapticFeedback.vibrate();
        VSPFeedback.showError(
          context,
          isAr
              ? 'يرجى إدخال رقم هاتف صحيح (11 رقماً) لإرسال الوصل، أو اترك الحقل فارغاً'
              : 'Please enter a valid phone number or leave blank',
        );
        return;
      }
    }

    final auth = context.read<AuthProvider?>();
    final ownerId = auth?.currentUser?.id;
    if (auth == null || ownerId == null || ownerId != _draftOwner || !auth.isOwner ||
        (widget.stadium.ownerId.isNotEmpty && widget.stadium.ownerId != ownerId)) {
      setState(() => _slotIssue = isAr ? 'سجّل الدخول بحساب الملعب مرة تانية.' : 'Sign in again with the venue account.');
      return;
    }
    final repository = context.read<OwnerRepository?>() ?? OwnerRepository();
    final bookingProvider = context.read<BookingProvider>();
    final start = widget.startTime;
    final end = _effectiveEndTime;
    final cleanPhone = rawPhone.isEmpty ? null : PhoneUtils.normalize(rawPhone);
    setState(() {
      _isSaving = true;
      _slotIssue = null;
    });
    HapticFeedback.mediumImpact();

    try {
      final response = await repository.createManualBookingAtomic(
        ownerId: ownerId,
        stadiumId: widget.stadium.id,
        startTime: start,
        endTime: end,
        customerName: customerName,
        customerPhone: cleanPhone,
        totalPrice: totalPrice,
        collectedAmount: paidAmount,
        playerCount: 1,
      );
      if (!mounted || auth.currentUser?.id != ownerId) return;
      if (response is Map && response['success'] == false) {
        final code = (response['code'] ?? response['error'])?.toString().toLowerCase() ?? '';
        final conflict = code.contains('conflict') || code.contains('slot_locked_or_taken') ||
            code.contains('prevent_double_booking') || code.contains('duplicate');
        setState(() {
          _mustRecheck = conflict;
          _slotIssue = conflict
              ? (isAr ? 'الموعد اتحجز. اختار موعد تاني؛ بيانات العميل محفوظة.' : 'This slot was taken. Choose another slot; your customer details will stay.')
              : (isAr ? 'تعذّر تأكيد الحجز. راجع البيانات وحاول تاني.' : 'Booking not confirmed. Check the details and try again.');
        });
        if (conflict) {
          bookingProvider.loadOwnerBookings(ownerId, forceRefresh: true);
        }
        return;
      }
      final bookingId = response is Map ? response['booking_id']?.toString() : null;
      if (response is! Map || response['success'] != true ||
          bookingId == null || bookingId.isEmpty) {
        _flagUnknown(isAr, bookingProvider, ownerId);
        return;
      }
      final actualTotal = _readMoney(response['total_price']);
      final actualCash = _readMoney(response['collected_amount']);
      final host = widget.receiptContext;
      final stadium = widget.stadium;
      HapticFeedback.lightImpact();
      bookingProvider.loadOwnerBookings(ownerId);
      Navigator.pop(context, true);

      if (host == null || !host.mounted || auth.currentUser?.id != ownerId) return;
      if (cleanPhone != null && actualTotal != null && actualCash != null &&
          actualTotal >= 0 && actualCash >= 0 && actualCash <= actualTotal) {
        showQuickBookingReceiptSheet(
          context: host,
          stadium: stadium,
          bookingRef: bookingId.length >= 8 ? bookingId.substring(0, 8).toUpperCase() : bookingId,
          customerName: customerName,
          customerPhone: cleanPhone,
          startTime: start,
          endTime: end,
          totalPrice: actualTotal,
          paidAmount: actualCash,
          isAr: isAr,
        );
      } else {
        VSPFeedback.showSuccess(host, isAr ? 'تم تأكيد الحجز' : 'Booking confirmed');
      }
    } catch (_) {
      if (mounted && auth.currentUser?.id == ownerId) {
        _flagUnknown(isAr, bookingProvider, ownerId);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  static double? _readMoney(Object? value) {
    final parsed = value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
    return parsed?.isFinite == true ? parsed : null;
  }

  void _flagUnknown(bool ar, BookingProvider provider, String ownerId) {
    setState(() {
      _mustRecheck = true;
      _slotIssue = ar
          ? 'لسه ما اتأكدناش من حفظ الحجز. راجع الجدول قبل ما تعيد المحاولة.'
          : 'Booking status is unclear. Check the schedule before trying again.';
    });
    provider.loadOwnerBookings(ownerId, forceRefresh: true);
  }

  void _chooseAnotherSlot() {
    final current = context.read<AuthProvider?>()?.currentUser?.id;
    if (current != null && current == _draftOwner) {
      widget.onChooseAnotherSlot?.call(QuickPhoneBookingDraft(
        current, _customerNameController.text, _phoneController.text, _paidAmountController.text,
        _selectedDurationMinutes,
      ));
    }
    Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final locale = isAr ? 'ar' : 'en';
    final dateStr = VSPManualBookingClock.dayLabel(widget.startTime, locale);
    final dynamicSlotWindow = VSPManualBookingClock.window(widget.startTime, _effectiveEndTime, locale);
    final afterMidnight = !VSPManualBookingClock.sameCivilDay(widget.date, widget.startTime);
    final shiftDate = VSPManualBookingClock.dayLabel(widget.date, locale);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(
        bottom: bottomInset,
      ),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          VSPSpacing.lg,
          VSPSpacing.lg,
          VSPSpacing.lg,
          bottomInset > 0 ? VSPSpacing.md : (bottomPadding > 0 ? bottomPadding + 16 : 24),
        ),
        decoration: const BoxDecoration(
          color: VSPColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VSPColors.divider,
                    borderRadius: BorderRadius.circular(VspCorner.track),
                  ),
                ),
              ),
              const SizedBox(height: VSPSpacing.lg),
              Text(
                isAr ? 'حجز يدوي' : 'Manual Booking',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: VspTypeSize.section,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: VspSpace.tight),

              Wrap(
                spacing: VSPSpacing.sm,
                runSpacing: VSPSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Iconsax.location_copy, color: VSPColors.textSecondary, size: 13),
                      const SizedBox(width: VSPSpacing.xs),
                      Flexible(
                        child: Text(
                          widget.stadium.name,
                          style: const TextStyle(color: Colors.white70, fontSize: VspTypeSize.label, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    dateStr,
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                  ),
                  Text(
                    dynamicSlotWindow,
                    style: const TextStyle(color: VSPColors.accent, fontWeight: FontWeight.w700, fontSize: VspTypeSize.label),
                  ),
                ],
              ),
              if (afterMidnight)
                Text(isAr ? 'وردية $shiftDate' : 'Shift: $shiftDate',
                  style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label)),
              const SizedBox(height: VspSpace.roomy),

              // Duration Selector
              QuickBookingDurationSection(
                availableDurations: _availableDurations,
                selectedDurationMinutes: _selectedDurationMinutes,
                onDurationChanged: (mins) => setState(() => _selectedDurationMinutes = mins),
                maxAvailableMinutes: widget.maxAvailableMinutes,
                nextObstacleType: widget.nextObstacleType,
                nextObstacleTime: widget.nextObstacleTime,
              ),
              const SizedBox(height: VSPSpacing.lg),

              // Customer Inputs
              QuickBookingCustomerFields(
                customerNameController: _customerNameController,
                phoneController: _phoneController,
              ),
              const SizedBox(height: VSPSpacing.lg),

              // Payment Section
              QuickBookingPaymentSection(
                paidAmountController: _paidAmountController,
                totalPrice: _totalPrice,
                currentPaidAmount: _currentPaidAmount,
                isFullyPaid: _isFullyPaid,
                isPartiallyPaid: _isPartiallyPaid,
                remainingBalance: _remainingBalance,
                minDepositAmount: widget.stadium.depositAmount > 0 ? widget.stadium.depositAmount : null,
                onSelectQuickAmount: _setPaidAmount,
              ),
              const SizedBox(height: VSPSpacing.xl),

              if (_slotIssue != null)
                Semantics(
                  liveRegion: true,
                  child: Text(_slotIssue!, style: const TextStyle(color: VSPColors.error)),
                ),
              if (_mustRecheck)
                TextButton(
                  onPressed: _chooseAnotherSlot,
                  child: Text(isAr ? 'الرجوع للجدول' : 'Back to schedule'),
                ),
              // Submit Button
              PrimaryButton(
                text: isAr ? 'تأكيد الحجز الفوري' : 'Confirm Instant Booking',
                height: 52,
                isLoading: _isSaving,
                onPressed: _mustRecheck ? null : _handleQuickBooking,
              ),
              const SizedBox(height: VSPSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}
