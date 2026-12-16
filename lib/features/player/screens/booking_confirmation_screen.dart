import '../widgets/booking/repeat_booking_suggestion.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/booking_provider.dart';
import '../../../core/repositories/gamification_repository.dart';
import '../../../core/repositories/team_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/app_date_formatter.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../data/models.dart';
import '../../../data/models/team_gamification_models.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../widgets/booking/booking_bottom_bar.dart';
import '../widgets/booking/booking_confirmation_handler.dart';
import '../widgets/booking/booking_date_selector.dart';
import '../widgets/booking/booking_financial_summary.dart';
import '../widgets/booking/booking_slot_calculator.dart';
import '../widgets/booking/booking_slot_models.dart';
import '../widgets/booking/booking_slot_stream_section.dart';
import 'booking_success_screen.dart';

export '../widgets/booking/booking_slot_models.dart' show TimeSlotItem;

class BookingConfirmationScreen extends StatefulWidget {
  final Stadium stadium;
  final DateTime? selectedDate;
  final String bookingType; // 'Personal', 'Team', 'Challenge'
  final Team? opponentTeam;
  final List<String>? initialSelectedSlots;
  final RepeatBookingSuggestion? repeatSuggestion;

  const BookingConfirmationScreen({
    super.key,
    required this.stadium,
    this.selectedDate,
    this.bookingType = 'Personal',
    this.opponentTeam,
    this.initialSelectedSlots,
    this.repeatSuggestion,
  });

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  late DateTime _selectedDate;
  final List<String> _selectedTimeSlots = [];
  bool _isBallRented = false;
  bool _isPrivate = true;
  bool _isLoading = false;
  final int _currentPlayers = 1;
  int _initialPlayersCount = 1;
  String? _userTeamId;
  String? _userTeamName;
  MonthlyFreeHourAward? _eligibleFreeHourAward;
  bool _useFreeHourAward = false;
  bool _awardUnavailableForVenue = false;
  bool _awardOutcomeUncertain = false;
  bool _awardConfirmed = false;
  String? _awardSelectionMessage;
  List<TimeSlotItem> _timeSlots = [];
  bool _isSlotsInitialized = false;

  DateTime get _operationalBaseDate =>
      AppDateFormatter.getOperationalDate(DateTime.now());

  bool get _isOpenJoin =>
      BookingConfirmationHandler.isOpenJoin(widget.bookingType);
  bool get _isChallenge =>
      BookingConfirmationHandler.isChallenge(widget.bookingType);

  double get _slotPrice => widget.stadium.basePrice / 2;
  double get _ballPrice =>
      widget.stadium.ballPrice > 0 ? widget.stadium.ballPrice : 0;

  double get _totalPrice {
    if (_useFreeHourAward) return 0.0;
    double total = _selectedTimeSlots.length * _slotPrice;
    if (_isBallRented) total += _ballPrice;
    return total;
  }

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.selectedDate ?? _operationalBaseDate;
    if (widget.initialSelectedSlots != null) {
      _selectedTimeSlots.addAll(widget.initialSelectedSlots!);
    }
    _isPrivate = true;
    _fetchUserTeam();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isSlotsInitialized) {
      _isSlotsInitialized = true;
      _generateDynamicTimeSlots();
    }
  }

  Future<void> _fetchUserTeam() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?.uid;
    if (userId != null) {
      final teams = await TeamRepository().getUserTeams(userId);
      final draftTeamId = mounted ? context.read<BookingProvider>().currentDraft?.playerTeamId : null;
      final primaryTeam = _isChallenge
          ? teams.where((team) => team.captainId == userId && team.id == draftTeamId).firstOrNull
          : (teams.isNotEmpty ? teams.first : null);
      MonthlyFreeHourAward? matchingAward;
      var hasIssuedAward = false;
      if (!_isOpenJoin && !_isChallenge) {
        final stadiumGov = (widget.stadium.governorate ?? '')
            .trim()
            .toLowerCase();
        for (final t in teams.where((t) => t.captainId == userId)) {
          final profile = await GamificationRepository.instance
              .getTeamGamificationProfile(t.id);
          if (profile == null) continue;
          for (final award in profile.freeHourAwards) {
            if (award.status != 'issued' || award.id.isEmpty) continue;
            hasIssuedAward = true;
            if (stadiumGov.isNotEmpty &&
                widget.stadium.isVerified &&
                !widget.stadium.isBlocked &&
                award.governorate.trim().toLowerCase() == stadiumGov) {
              matchingAward = award;
              break;
            }
          }
          if (matchingAward != null) break;
        }
      }
      if (mounted && authProvider.currentUser?.uid == userId) {
        setState(() {
          _awardUnavailableForVenue = hasIssuedAward && matchingAward == null;
          _userTeamId = primaryTeam?.id;
          _userTeamName = primaryTeam?.name;
          _eligibleFreeHourAward = matchingAward;
        });
      }
    }
  }

  void _generateDynamicTimeSlots() {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() {
      _timeSlots = BookingSlotCalculator.generateDynamicTimeSlots(
        stadium: widget.stadium,
        isArabic: isArabic,
      );
    });
  }

  void _onTimeSlotTap(String slotKey, List<Booking> existingBookings) {
    if (_isLoading || _awardConfirmed || _awardOutcomeUncertain) return;
    if (_useFreeHourAward) {
      final slots = BookingSlotCalculator.availableFreeHour(
        startKey: slotKey,
        schedule: _timeSlots,
        stadium: widget.stadium,
        selectedDate: _selectedDate,
        existingBookings: existingBookings,
        now: DateTime.now(),
      );
      setState(() {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        _awardSelectionMessage = slots.isEmpty
            ? (ar
                  ? 'الميعاد ده مفيهوش ساعة كاملة متاحة. اختار بداية تانية.'
                  : 'A full hour is not available at that time. Choose another start.')
            : null;
        if (slots.isNotEmpty) {
          _selectedTimeSlots
            ..clear()
            ..addAll(slots);
        }
      });
      return;
    }
    setState(() {
      final updated = BookingSlotCalculator.calculateNewSelectedSlots(
        slotKey: slotKey,
        currentSelectedSlots: _selectedTimeSlots,
        timeSlots: _timeSlots,
        stadium: widget.stadium,
        selectedDate: _selectedDate,
        existingBookings: existingBookings,
      );
      _selectedTimeSlots.clear();
      _selectedTimeSlots.addAll(updated);
    });
  }

  String _awardError(String? code, bool ar) => switch (code) {
    'SLOT_ALREADY_BOOKED' || 'INVALID_STADIUM_WINDOW' =>
      ar
          ? 'الساعة المختارة ما بقتش متاحة.'
          : 'The selected hour is no longer available.',
    'STADIUM_UNAVAILABLE' || 'GOVERNORATE_MISMATCH_WITH_AWARD' =>
      ar
          ? 'الجائزة مش متاحة للملعب ده.'
          : 'This venue is not eligible for the award.',
    'AWARD_NOT_FOUND' || 'AWARD_ALREADY_USED_OR_VOID' || 'CAPTAIN_ONLY' =>
      ar
          ? 'الجائزة مش متاحة للاستخدام دلوقتي.'
          : 'This award is no longer available.',
    _ => ar ? 'تعذّر استخدام الجائزة.' : 'Could not redeem the award.',
  };

  Future<void> _confirmFreeHour() async {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final award = _eligibleFreeHourAward;
    final selected = List<String>.of(_selectedTimeSlots);
    final selectedDate = _selectedDate;
    final auth = context.read<AuthProvider>();
    final owner = auth.currentUser?.uid;
    if (award == null || owner == null || selected.length != 2) {
      VSPFeedback.showInfo(
        context,
        ar
            ? 'اختار بداية ساعة متاحة لاستخدام الجائزة.'
            : 'Choose the start of an available hour to use the award.',
      );
      return;
    }

    final bookingProvider = context.read<BookingProvider>();
    setState(() => _isLoading = true);
    var submitted = false;
    try {
      final existing = await bookingProvider
          .getBookingsForStadium(widget.stadium.id, selectedDate)
          .first
          .timeout(const Duration(seconds: 4));
      if (!mounted || auth.currentUser?.uid != owner) return;
      final pair = BookingSlotCalculator.availableFreeHour(
        startKey: selected.first,
        schedule: _timeSlots,
        stadium: widget.stadium,
        selectedDate: selectedDate,
        existingBookings: existing,
        now: DateTime.now(),
      );
      if (pair.length != 2 || pair[1] != selected[1]) {
        setState(
          () => _awardSelectionMessage = _awardError('SLOT_ALREADY_BOOKED', ar),
        );
        VSPFeedback.showInfo(context, _awardSelectionMessage!);
        return;
      }
      final start = BookingSlotCalculator.getSlotDateTime(
        slotKey: pair.first,
        stadium: widget.stadium,
        selectedDate: selectedDate,
      );
      submitted = true;
      final reply = await GamificationRepository.instance
          .bookStadiumWithMonthlyAward(
            awardId: award.id,
            stadiumId: widget.stadium.id,
            startTime: start,
            endTime: start.add(const Duration(hours: 1)),
          );
      if (!mounted || auth.currentUser?.uid != owner) return;
      if (reply['success'] != true) {
        if (reply['success'] != false || reply['error'] == 'UNKNOWN_ERROR') {
          throw StateError('Award redemption was not acknowledged.');
        }
        setState(
          () => _awardSelectionMessage = _awardError(
            reply['error']?.toString(),
            ar,
          ),
        );
        VSPFeedback.showError(context, _awardSelectionMessage!);
        return;
      }
      setState(() {
        _awardConfirmed = true;
        _awardSelectionMessage = ar
            ? 'الساعة اتحجزت. هتلاقي الحجز في حجوزاتي.'
            : 'Your free hour is booked. Find it in My Bookings.';
      });
      final bookingId = reply['booking_id']?.toString();
      if (bookingId == null || bookingId.isEmpty) return;
      final booking = await bookingProvider.getBookingById(bookingId);
      if (!mounted || auth.currentUser?.uid != owner || booking == null) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BookingSuccessScreen(booking: booking),
        ),
      );
    } catch (_) {
      if (!mounted || _awardConfirmed || auth.currentUser?.uid != owner) return;
      setState(() {
        _awardOutcomeUncertain = submitted;
        _awardSelectionMessage = submitted
            ? (ar
                  ? 'النتيجة لسه مش مؤكدة. راجع حجوزاتي قبل ما تحاول تاني.'
                  : 'The result is not confirmed. Check My Bookings before trying again.')
            : (ar
                  ? 'تعذّر التحقق من المواعيد. جرّب تاني.'
                  : 'Could not check availability. Try again.');
      });
      VSPFeedback.showError(context, _awardSelectionMessage!);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleBookingConfirmation() async {
    if (_isLoading || _awardConfirmed || _awardOutcomeUncertain) return;
    if (_useFreeHourAward) {
      await _confirmFreeHour();
      return;
    }

    await BookingConfirmationHandler.run(
      context: context,
      stadium: widget.stadium,
      bookingType: widget.bookingType,
      opponentTeam: widget.opponentTeam,
      selectedTimeSlots: List.unmodifiable(_selectedTimeSlots),
      selectedDate: _selectedDate,
      timeSlots: _timeSlots,
      isBallRented: _isBallRented,
      isPrivate: _isPrivate,
      totalPrice: _totalPrice,
      initialPlayersCount: _initialPlayersCount,
      currentPlayers: _currentPlayers,
      userTeamId: _userTeamId,
      userTeamName: _userTeamName,
      onLoadingChanged: (loading) => setState(() => _isLoading = loading),
      onSlotsCleared: () => setState(() => _selectedTimeSlots.clear()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final canEditAward =
        !_isLoading && !_awardConfirmed && !_awardOutcomeUncertain;
    final isAr = l10n.localeName.startsWith('ar');
    final isSlotSelected =
        canEditAward &&
        (_useFreeHourAward
            ? _selectedTimeSlots.length == 2
            : _selectedTimeSlots.isNotEmpty);
    final hasBallOption = widget.stadium.hasBall || _ballPrice > 0;
    final maxPlayers = widget.stadium.totalFieldCapacity > 1
        ? widget.stadium.totalFieldCapacity - 1
        : 1;

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        leading: const VSPBackButton(),
        centerTitle: true,
        title: Text(
          l10n.bookNow,
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final stickyDates = constraints.maxHeight >= 260;
          final dateSelector = BookingDateSelector(
            selectedDate: _selectedDate,
            operationalBaseDate: _operationalBaseDate,
            onDateChanged: (date) {
              if (!canEditAward) return;
              setState(() {
                _selectedDate = date;
                _selectedTimeSlots.clear();
                _awardSelectionMessage = null;
              });
            },
          );
          final content = SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, VSPSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!stickyDates) dateSelector,
                Text(
                  l10n.selectTime,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                BookingSlotStreamSection(
                  key: ValueKey(_selectedDate),
                  repeatSuggestion:
                      !_useFreeHourAward &&
                          widget.repeatSuggestion?.date == _selectedDate
                      ? widget.repeatSuggestion
                      : null,
                  onSuggestedSlotsSelected: (slots) => setState(() {
                    _selectedTimeSlots
                      ..clear()
                      ..addAll(slots);
                  }),
                  stadiumId: widget.stadium.id,
                  stadium: widget.stadium,
                  selectedDate: _selectedDate,
                  timeSlots: _timeSlots,
                  selectedTimeSlots: List.unmodifiable(_selectedTimeSlots),
                  onSlotTap: _onTimeSlotTap,
                  onRetry: () => setState(() {}),
                ),
                if (_awardSelectionMessage != null || _awardUnavailableForVenue)
                  Padding(
                    padding: const EdgeInsets.only(top: VSPSpacing.sm),
                    child: Text(
                      _awardSelectionMessage ??
                          (isAr
                              ? 'جائزة فريقك مش متاحة للملعب ده.'
                              : 'Your team award is not available at this venue.'),
                      style: const TextStyle(color: VSPColors.textSecondary),
                    ),
                  ),
                if (_eligibleFreeHourAward != null &&
                    !_isOpenJoin &&
                    !_isChallenge) ...[
                  const SizedBox(height: VSPSpacing.md),
                  Builder(
                    builder: (context) {
                      final isArabic =
                          Localizations.localeOf(context).languageCode == 'ar';
                      return Container(
                        padding: const EdgeInsets.all(VSPSpacing.md),
                        decoration: BoxDecoration(
                          color: _useFreeHourAward
                              ? VSPColors.accent.withValues(alpha: 0.14)
                              : VSPColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(VSPRadius.md),
                          border: Border.all(
                            color: _useFreeHourAward
                                ? VSPColors.accent
                                : VSPColors.divider,
                          ),
                        ),
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: VSPColors.accent,
                          secondary: const Icon(
                            Iconsax.gift_copy,
                            color: VSPColors.accent,
                          ),
                          title: Text(
                            isArabic
                                ? 'استخدام جائزة الساعة المجانية (بطل ${_eligibleFreeHourAward!.monthKey})'
                                : 'Redeem Monthly Champion Free Hour (${_eligibleFreeHourAward!.monthKey})',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: VspTypeSize.bodySmall,
                            ),
                          ),
                          subtitle: Text(
                            isArabic
                                ? 'اختار وقت البداية. الجائزة بتغطي ساعة كاملة للملعب من غير إضافات.'
                                : 'Choose a start time. The award covers one pitch hour, without extras.',
                            style: const TextStyle(
                              color: VSPColors.textSecondary,
                              fontSize: VspTypeSize.label,
                            ),
                          ),
                          value: _useFreeHourAward,
                          onChanged: !canEditAward
                              ? null
                              : (val) => setState(() {
                                  _useFreeHourAward = val;
                                  _awardSelectionMessage = null;
                                  if (val) {
                                    _selectedTimeSlots.clear();
                                    _isBallRented = false;
                                  }
                                }),
                        ),
                      );
                    },
                  ),
                ],
                BookingFinancialSummary(
                  stadium: widget.stadium,
                  totalPrice: _totalPrice,
                  bookingTypeLabel: switch ((_isOpenJoin, _isChallenge)) {
                    (true, _) =>
                      l10n.localeName.startsWith('ar')
                          ? 'حجز خاص بدعوة'
                          : 'Private match',
                    (_, true) =>
                      l10n.localeName.startsWith('ar')
                          ? 'تحدي فريق'
                          : 'Team challenge',
                    _ =>
                      l10n.localeName.startsWith('ar')
                          ? 'حجز ملعب عادي'
                          : 'Standard pitch booking',
                  },
                ),
                const SizedBox(height: VSPSpacing.xl),
              ],
            ),
          );
          return stickyDates
              ? Column(
                  children: [
                    dateSelector,
                    Expanded(child: content),
                  ],
                )
              : content;
        },
      ),
      bottomNavigationBar: BookingBottomBar(
        isOpenJoin: _isOpenJoin,
        isPrivate: _isOpenJoin ? true : _isPrivate,
        onPrivateChanged: (_) {},
        initialPlayersCount: _initialPlayersCount,
        maxPlayersCount: maxPlayers,
        onPlayersCountChanged: (count) =>
            setState(() => _initialPlayersCount = count),
        hasBallOption: hasBallOption && !_useFreeHourAward,
        isBallRented: _isBallRented,
        onBallRentedChanged: (val) => setState(() => _isBallRented = val),
        ballPrice: _ballPrice,
        totalPrice: _totalPrice,
        depositAmount: 0.0,
        needsDeposit: false,
        isSlotSelected: isSlotSelected,
        isLoading: _isLoading,
        onConfirmPressed: _handleBookingConfirmation,
      ),
    );
  }
}
