import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/repositories/tournament_repository.dart';
import '../../../core/repositories/tournament/tournament_checkout_receipt.dart';
import '../../../core/repositories/user_repository.dart';
import '../../../core/services/paymob_service.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/vsp_ui.dart';
import '../../../core/utils/arabic_plural_utils.dart';
import '../../../core/utils/roster_parser_utils.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../data/models.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../widgets/championship_checkout/checkout_championship_header.dart';
import '../widgets/championship_checkout/tournament_lineup_session.dart';
import '../widgets/championship_checkout/checkout_financial_card.dart';
import '../widgets/championship_checkout/checkout_guest_players_section.dart';
import '../widgets/championship_checkout/checkout_squad_requirement_card.dart';
import '../widgets/championship_checkout/checkout_team_members_list.dart';
import 'payment_gateway_screen.dart';
import 'tournament_registration_success_screen.dart';

class ChampionshipCheckoutScreen extends StatefulWidget {
  final Championship championship;
  final Team team;

  const ChampionshipCheckoutScreen({
    super.key,
    required this.championship,
    required this.team,
  });

  @override
  State<ChampionshipCheckoutScreen> createState() => _ChampionshipCheckoutScreenState();
}

class _ChampionshipCheckoutScreenState extends State<ChampionshipCheckoutScreen> {
  final List<String> _selectedPlayerIds = [];
  final List<String> _offlineGuestNames = [];
  final TextEditingController _guestController = TextEditingController();

  List<Map<String, dynamic>> _teamMembers = [];
  bool _isLoadingMembers = true;
  bool _isSubmitting = false;
  TournamentCheckoutReceipt? _checkoutReceipt;
  bool _isCheckingExistingOrder = false;
  String? _orderToken;
  String? _orderReference;
  late final TournamentLineupSession _lineupSession;
  late final TournamentLineupScope _lineupScope;
  late final int _lineupGeneration;

  bool get _checkingPaymentOnly => _orderReference != null ||
      (_checkoutReceipt != null && !_checkoutReceipt!.canStartPayment);

  bool _isSameCaptain(String? id) => mounted && id != null &&
      id == widget.team.captainId && id == _lineupScope.captainId &&
      widget.team.id == _lineupScope.teamId &&
      widget.championship.id == _lineupScope.tournamentId &&
      context.read<AuthProvider>().currentUser?.uid == id &&
      _lineupSession.owns(_lineupScope, _lineupGeneration);

  void _saveLineup() {
    if (!_isSameCaptain(_lineupScope.captainId)) return;
    _lineupSession.save(_lineupScope, _lineupGeneration,
        memberIds: _selectedPlayerIds, guests: _offlineGuestNames);
  }

  void _forgetLineup() => _lineupSession.forget(_lineupScope, _lineupGeneration);

  PaymobFeePolicy? _feePolicy;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _lineupSession = TournamentLineupSession.bind(auth,
        currentAccount: () => auth.currentUser?.uid, addAuthListener: auth.addListener);
    _lineupScope = (captainId: widget.team.captainId, teamId: widget.team.id,
        tournamentId: widget.championship.id);
    _lineupGeneration = _lineupSession.generation;
    if (!_isSameCaptain(auth.currentUser?.uid)) return;
    _loadTeamMembers();
    _loadFeePolicy();
    if (widget.championship.entryFee > 0) _loadCheckoutStatus();
  }

  @override
  void dispose() {
    _guestController.dispose();
    super.dispose();
  }

  Future<void> _loadFeePolicy() async {
    final policy = await PaymobService.fetchFeePolicy();
    if (!mounted) return;
    setState(() => _feePolicy = policy);
  }

  Future<void> _loadCheckoutStatus() async {
    setState(() => _isCheckingExistingOrder = true);
    try {
      final captain = context.read<AuthProvider>().currentUser?.uid;
      if (!_isSameCaptain(captain)) return;
      final receipt = await _readCheckout(captain!);
      if (!_isSameCaptain(captain)) return;
      if (receipt.state == TournamentCheckoutState.registered) _forgetLineup();
      setState(() => _checkoutReceipt = receipt);
    } catch (_) {
      if (mounted) {
        setState(() => _checkoutReceipt =
            const TournamentCheckoutReceipt(TournamentCheckoutState.unavailable));
      }
    } finally {
      if (mounted) setState(() => _isCheckingExistingOrder = false);
    }
  }

  Future<TournamentCheckoutReceipt> _readCheckout(String captain) =>
      TournamentRepository().readTournamentCheckout(
        championshipId: widget.championship.id, teamId: widget.team.id, captainId: captain,
      );

  Future<void> _loadTeamMembers() async {
    try {
      final response = await UserRepository().getUserSummariesByIds(widget.team.memberUids);
      if (!_isSameCaptain(_lineupScope.captainId)) return;
      _teamMembers = List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error loading team members: $e');
    }

    for (final uid in widget.team.memberUids) {
      if (!_teamMembers.any((m) => m['id'] == uid)) {
        _teamMembers.add({
          'id': uid,
          'name': uid == widget.team.captainId ? widget.team.captainName : 'لاعب ${_teamMembers.length + 1}',
          'profile_image_url': '',
        });
      }
    }

    if (!_isSameCaptain(_lineupScope.captainId)) return;
    final captainId = widget.team.captainId;
    final restored = _checkoutReceipt?.state == TournamentCheckoutState.registered
        ? null
        : _lineupSession.restore(_lineupScope, _lineupGeneration,
            availableMembers: widget.team.memberUids,
            maximum: widget.championship.maxPlayersPerTeam);
    if (restored != null) {
      _selectedPlayerIds.addAll(restored.memberIds);
      _offlineGuestNames.addAll(restored.guests);
    }
    if (widget.championship.maxPlayersPerTeam > 0 &&
        widget.team.memberUids.contains(captainId) && !_selectedPlayerIds.contains(captainId)) {
      _selectedPlayerIds.add(captainId);
    }

    setState(() => _isLoadingMembers = false);
  }

  void _addGuestPlayer() {
    final name = _guestController.text.trim();
    if (name.isEmpty) return;
    if (_offlineGuestNames.contains(name)) return;

    final maxPlayers = widget.championship.maxPlayersPerTeam;
    if (_selectedPlayerIds.length + _offlineGuestNames.length >= maxPlayers) {
      VSPFeedback.showError(context, 'تجاوزت الحد الأقصى للاعبين (${ArabicPluralUtils.formatPlayerCount(maxPlayers, isArabic: true)})!');
      return;
    }

    setState(() {
      _offlineGuestNames.add(name);
      _guestController.clear();
    });
    _saveLineup();
  }

  Future<void> _pasteFromWhatsApp() async {
    final captain = context.read<AuthProvider>().currentUser?.uid;
    final parsedNames = await RosterParserUtils.showImportSquadDialog(context);
    if (!_isSameCaptain(captain) || _checkingPaymentOnly || _isCheckingExistingOrder || _isSubmitting) return;
    if (parsedNames.isEmpty) {
      if (mounted) VSPFeedback.showError(context, 'لم يتم العثور على أسماء واضحة في النص الملصوق.');
      return;
    }

    final maxPlayers = widget.championship.maxPlayersPerTeam;
    int addedCount = 0;

    setState(() {
      for (final name in parsedNames) {
        if (_selectedPlayerIds.length + _offlineGuestNames.length >= maxPlayers) break;
        if (!_offlineGuestNames.contains(name)) {
          _offlineGuestNames.add(name);
          addedCount++;
        }
      }
    });

    if (addedCount > 0 && mounted) {
      _saveLineup();
      HapticFeedback.mediumImpact();
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      VSPFeedback.showSuccess(
        context,
        isArabic
            ? 'تمت إضافة ${ArabicPluralUtils.formatPlayerCount(addedCount, isArabic: true)} من نص التشكيلة بنجاح!'
            : 'Successfully added $addedCount players from WhatsApp text!',
      );
    }
  }

  Future<void> _handleConfirmAndPay() async {
    if (_isSubmitting || _isCheckingExistingOrder) return;
    final captain = context.read<AuthProvider>().currentUser?.uid;
    if (!_isSameCaptain(captain)) return;

    final minPlayers = widget.championship.minPlayersPerTeam;
    final maxPlayers = widget.championship.maxPlayersPerTeam;
    final entryFee = widget.championship.entryFee;
    final totalCount = _selectedPlayerIds.length + _offlineGuestNames.length;

    setState(() => _isSubmitting = true);
    try {
      if (entryFee > 0) {
        final receipt = await _readCheckout(captain!);
        if (!_isSameCaptain(captain)) return;
        if (!receipt.canStartPayment || _orderReference != null) {
          _displayCheckout(receipt);
          return;
        }
        setState(() => _checkoutReceipt = receipt);
      }
      if (totalCount < minPlayers || totalCount > maxPlayers) return;

      // فحص تكرار اللاعبين في فرق أخرى بالبطولة
      final duplicatePlayers = await TournamentRepository().checkDuplicatePlayersInChampionship(
        championshipId: widget.championship.id,
        currentTeamId: widget.team.id,
        playerIds: _selectedPlayerIds,
        guestNames: _offlineGuestNames,
      );

      if (duplicatePlayers.isNotEmpty) {
        if (mounted) {
          final isArabic = Localizations.localeOf(context).languageCode == 'ar';
          final dupNamesStr = duplicatePlayers.join('، ');
          VSPFeedback.showError(
            context,
            isArabic
                ? 'عذراً! اللاعبون التالي أسماؤهم مسجلون بالفعل في فرق أخرى داخل هذه البطولة: ($dupNamesStr). يرجى تعديل التشكيلة أولاً.'
                : 'The following players are already registered in other teams for this tournament: ($dupNamesStr). Please adjust your roster.',
          );
        }
        return;
      }

      if (!_isSameCaptain(captain)) return;
      if (entryFee > 0) {
        final idempotencyKey = _orderToken ??= const Uuid().v4();
        final order = await TournamentRepository().createTournamentOrder(
          championshipId: widget.championship.id,
          teamId: widget.team.id,
          idempotencyKey: idempotencyKey,
          playerIds: _selectedPlayerIds,
          guestNames: _offlineGuestNames,
        );

        if (!_isSameCaptain(captain)) return;
        final orderReference = order?['order_reference']?.toString();
        if (orderReference == null || orderReference.isEmpty) {
          throw Exception('تعذر إنشاء طلب الدفع الآمن للبطولة.');
        }

        setState(() => _orderReference = orderReference);
        final draft = BookingDraft(
          stadiumId: '00000000-0000-0000-0000-000000000000',
          stadiumName: 'بطولة: ${widget.championship.name}',
          stadiumImageUrl: widget.championship.logoUrl,
          ownerId: widget.championship.ownerId,
          startTime: widget.championship.startDate,
          endTime: widget.championship.endDate,
          bookingType: BookingType.team,
          playerTeamId: widget.team.id,
          playerTeamName: widget.team.name,
          totalPrice: entryFee,
          isPaid: false,
          isPrivate: false,
          rentBall: false,
          currentPlayers: totalCount,
          totalFieldCapacity: maxPlayers,
          depositPaid: entryFee,
          isDepositPaid: false,
          needsDeposit: true,
        );

        if (mounted) {
          await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => PaymentGatewayScreen(
                bookingDraft: draft,
                forceFullPayment: true,
                isTournamentPayment: true,
                existingBookingId: orderReference,
              ),
            ),
          );

          if (_isSameCaptain(captain)) {
            await _refreshExistingOrder(captain!);
          }
          return;
        }
      }
      await _executeJoinChampionship();
    } catch (e) {
      if (mounted) {
        final isArabic = Localizations.localeOf(context).languageCode == 'ar';
        VSPFeedback.showError(
          context,
          isArabic
              ? 'تعذّر التحقق من حالة التسجيل. راجع الحالة قبل الدفع مرة تانية.'
              : 'Could not check registration status. Check again before attempting payment.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _refreshExistingOrder(String captain) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final receipt = await _readCheckout(captain);
      if (!_isSameCaptain(captain)) return;
      if (receipt.state != TournamentCheckoutState.awaitingPayment || attempt == 2) {
        _displayCheckout(receipt);
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!_isSameCaptain(captain)) return;
    }
  }

  void _displayCheckout(TournamentCheckoutReceipt receipt) {
    if (!mounted) return;
    setState(() => _checkoutReceipt = receipt);
    if (receipt.state == TournamentCheckoutState.registered) {
      _forgetLineup();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TournamentRegistrationSuccessScreen(
            tournamentType: 'championship',
            tournamentId: widget.championship.id,
            orderReference: receipt.orderReference ?? _orderReference,
            teamId: widget.team.id,
            teamName: widget.team.name,
            initialTournamentName: widget.championship.name,
          ),
        ),
      );
    }
  }

  String _checkoutStatusMessage(bool ar) => switch (_checkoutReceipt?.state) {
    TournamentCheckoutState.awaitingPayment => ar
      ? 'في انتظار تأكيد الدفع. لسه الفريق ما اتسجّلش.'
      : 'Waiting for payment confirmation. The team is not registered yet.',
    TournamentCheckoutState.paidAwaitingRegistration => ar
      ? 'تم دفع الرسم. تسجيل الفريق لسه في انتظار التأكيد.'
      : 'The fee was paid. Team registration is awaiting confirmation.',
    TournamentCheckoutState.registered => ar
      ? 'تم تسجيل الفريق.' : 'The team is registered.',
    TournamentCheckoutState.noSeat => ar
      ? 'مفيش مقعد مؤكد للفريق. راجع حالة الدفع.'
      : 'No place was confirmed for the team. Check payment status.',
    TournamentCheckoutState.refundPending => ar
      ? 'الاسترداد قيد المعالجة.' : 'The refund is being processed.',
    TournamentCheckoutState.refunded => ar
      ? 'تم تسجيل الاسترداد.' : 'The refund was recorded.',
    TournamentCheckoutState.refundNeedsReview => ar
      ? 'الاسترداد محتاج مراجعة. تواصل مع الدعم من حسابك.'
      : 'The refund needs review. Contact support from your account.',
    _ => ar ? 'راجع حالة الطلب قبل محاولة الدفع مرة تانية.'
            : 'Check the order status before attempting another payment.',
  };

  Future<void> _executeJoinChampionship() async {
    final success = await TournamentRepository().joinChampionship(
      widget.championship.id,
      widget.team.id,
      selectedPlayerIds: _selectedPlayerIds,
      offlineGuestNames: _offlineGuestNames,
      isPaid: false,
    );

    if (!mounted || !_isSameCaptain(_lineupScope.captainId)) return;
    if (success) {
      _forgetLineup();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TournamentRegistrationSuccessScreen(
            tournamentType: 'championship',
            tournamentId: widget.championship.id,
            teamId: widget.team.id,
            teamName: widget.team.name,
            initialTournamentName: widget.championship.name,
          ),
        ),
      );
    } else {
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      VSPFeedback.showError(
        context,
        isArabic
            ? 'فشل الانضمام للبطولة، يرجى المحاولة مرة أخرى.'
            : 'Failed to join tournament, please try again.',
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final auth = context.watch<AuthProvider>();
    final captainId = widget.team.captainId;
    final canManage = _isSameCaptain(auth.currentUser?.uid);
    if (!canManage) {
      return Scaffold(
        appBar: AppBar(title: Text(isArabic ? 'تسجيل البطولة' : 'Tournament registration')),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(isArabic
              ? 'افتح التسجيل من الحساب الحالي لكابتن الفريق.'
              : 'Open registration from the current team captain account.'),
        )),
      );
    }
    final canEditSquad = !_checkingPaymentOnly && !_isCheckingExistingOrder && !_isSubmitting;

    final minPlayers = widget.championship.minPlayersPerTeam;
    final maxPlayers = widget.championship.maxPlayersPerTeam;
    final totalCount = _selectedPlayerIds.length + _offlineGuestNames.length;
    final isSelectionValid = totalCount >= minPlayers && totalCount <= maxPlayers;

    final entryFee = widget.championship.entryFee;
    final serviceFee = _feePolicy?.serviceFee(entryFee) ?? 0.0;
    final totalCheckoutPrice = _feePolicy?.total(entryFee) ?? entryFee;

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        leading: const VSPBackButton(),
        centerTitle: true,
        title: Text(
          isArabic ? 'التسجيل في البطولة' : 'Tournament Registration',
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(VSPSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VSPSectionHeader(
              title: isArabic ? 'أنت تسجل في' : 'You are registering in',
              subtitle: widget.championship.name,
              margin: const EdgeInsets.only(
                left: VSPSpacing.xs,
                right: VSPSpacing.xs,
                bottom: VSPSpacing.md,
              ),
            ),
            // 1. Championship Summary Header Card
            CheckoutChampionshipHeader(
              championship: widget.championship,
              team: widget.team,
            ),
            const SizedBox(height: VSPSpacing.lg),

            // 2. Squad selection — the completion gate
            VSPSectionHeader(
              title: isArabic ? 'التشكيلة' : 'Squad',
              subtitle: isSelectionValid
                  ? (isArabic ? 'التشكيلة مكتملة' : 'Squad is complete')
                  : (isArabic
                      ? (totalCount < minPlayers
                          ? 'اختار ${ArabicPluralUtils.formatPlayerCount(minPlayers - totalCount, isArabic: true)} إضافيين.'
                          : 'قلّل العدد لحد ${ArabicPluralUtils.formatPlayerCount(maxPlayers, isArabic: true)}.')
                      : (totalCount < minPlayers
                          ? 'Select ${minPlayers - totalCount} more to continue.'
                          : 'Reduce the squad to $maxPlayers players.')),
              margin: const EdgeInsets.only(
                top: VSPSpacing.sm,
                bottom: VSPSpacing.sm,
              ),
            ),
            CheckoutSquadRequirementCard(
              totalCount: totalCount,
              minPlayers: minPlayers,
              maxPlayers: maxPlayers,
              isSelectionValid: isSelectionValid,
            ),
            const SizedBox(height: VSPSpacing.md),

            // 3. Team Roster Selection List
            CheckoutTeamMembersList(
              teamMembers: _teamMembers,
              selectedPlayerIds: _selectedPlayerIds,
              isLoading: _isLoadingMembers,
              captainId: captainId,
              onTogglePlayer: (memberId) {
                if (!canEditSquad) return;
                if (!_selectedPlayerIds.contains(memberId) &&
                    totalCount >= maxPlayers) {
                  return;
                }
                setState(() {
                  if (_selectedPlayerIds.contains(memberId)) {
                    _selectedPlayerIds.remove(memberId);
                  } else {
                    _selectedPlayerIds.add(memberId);
                  }
                });
                _saveLineup();
              },
            ),
            const SizedBox(height: VSPSpacing.lg),

            // 4. Add Guest Players Section
            CheckoutGuestPlayersSection(
              guestController: _guestController,
              offlineGuestNames: _offlineGuestNames,
              minPlayers: minPlayers,
              totalCount: totalCount,
              onAddGuest: () { if (canEditSquad) _addGuestPlayer(); },
              onPasteFromWhatsApp: () async { if (canEditSquad) await _pasteFromWhatsApp(); },
              onRemoveGuest: (name) {
                if (!canEditSquad) return;
                setState(() => _offlineGuestNames.remove(name));
                _saveLineup();
              },
            ),
            const SizedBox(height: VSPSpacing.xl),

            if (_checkingPaymentOnly)
              VSPSectionHeader(
                title: isArabic ? 'حالة التسجيل والدفع' : 'Registration and payment status',
                subtitle: _checkoutStatusMessage(isArabic),
                margin: const EdgeInsets.only(bottom: VSPSpacing.md),
              ),
            // 5. Amount due
            if (!_checkingPaymentOnly) VSPSectionHeader(
              title: isArabic ? 'المبلغ المطلوب' : 'Amount due',
              margin: const EdgeInsets.only(bottom: VSPSpacing.sm),
            ),
            if (!_checkingPaymentOnly) CheckoutFinancialCard(
              entryFee: entryFee,
              serviceFee: serviceFee,
              totalCheckoutPrice: totalCheckoutPrice,
            ),
            const SizedBox(height: VSPSpacing.xxxl),
          ],
        ),
      ),

      // Sticky primary action
      bottomNavigationBar: VSPBottomActionBar(
        child: PrimaryButton(
          text: _checkingPaymentOnly
              ? (isArabic ? 'راجع حالة التسجيل' : 'Check registration status')
              : (entryFee > 0
                  ? (isArabic ? 'الانتقال للدفع الآمن' : 'Proceed to Secure Payment')
                  : (isArabic ? 'تأكيد الاشتراك في البطولة' : 'Confirm Registration')),
          isLoading: _isSubmitting || _isCheckingExistingOrder,
          onPressed: canManage && (_checkingPaymentOnly || isSelectionValid)
              && !_isSubmitting && !_isCheckingExistingOrder ? _handleConfirmAndPay : null,
        ),
      ),
    );
  }
}
