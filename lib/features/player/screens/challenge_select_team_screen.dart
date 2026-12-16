import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import '../../../core/providers/auth_provider.dart' as app_auth;
import '../../../core/providers/booking_provider.dart';
import '../../../core/repositories/gamification_repository.dart';
import '../../../core/repositories/team_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../core/utils/vsp_launcher_utils.dart';
import '../../../data/models.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../services/challenge_team_service.dart';
import '../widgets/challenge/challenge_team_card.dart';
import 'booking_confirmation_screen.dart';

/// الشاشة الرسمية لحجز مباريات التحدي (Challenge Match)
/// المسار المعتمد الوحيد: إدخال كود التحدي -> التحقق من السيرفر -> ظهور بطاقة الخصم -> المتابعة للحجز
class ChallengeSelectTeamScreen extends StatefulWidget {
  final Stadium stadium;
  final String bookingType;

  const ChallengeSelectTeamScreen({
    super.key,
    required this.stadium,
    required this.bookingType,
  });

  @override
  State<ChallengeSelectTeamScreen> createState() =>
      _ChallengeSelectTeamScreenState();
}

class _ChallengeSelectTeamScreenState extends State<ChallengeSelectTeamScreen> {
  final TextEditingController _challengeCodeController =
      TextEditingController();
  Team? _selectedTeam;
  Team? _userTeam;
  String? _appliedChallengeCode;
  bool _isLookingUpCode = false;
  bool _isGeneratingCode = false;
  Map<String, int>? _h2hStats;
  bool _isLoadingH2H = false;
  final Map<
    String,
    ({bool isRepeat, int seasonMatches, num winXp, num drawXp, num lossXp})
  >
  _repeatStatusMap = {};

  @override
  void initState() {
    super.initState();
    _loadUserTeam();
  }

  @override
  void dispose() {
    _challengeCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadUserTeam() async {
    final auth = Provider.of<app_auth.AuthProvider>(context, listen: false);
    final uid = auth.currentUser?.uid;
    if (uid != null) {
      final team = await TeamRepository().getUserTeam(uid);
      if (mounted) {
        setState(() {
          _userTeam = team;
        });
      }
    }
  }

  Future<void> _fetchRepeatStatusForTeam(String opponentTeamId) async {
    final myTeamId = _userTeam?.id;
    if (myTeamId == null || _repeatStatusMap.containsKey(opponentTeamId)) {
      return;
    }
    try {
      final status = await GamificationRepository.instance
          .getChallengeOpponentRepeatStatus(
            teamId: myTeamId,
            opponentTeamId: opponentTeamId,
          );
      if (mounted) {
        setState(() {
          _repeatStatusMap[opponentTeamId] = status;
        });
      }
    } catch (e) {
      debugPrint('Error checking repeat status for team $opponentTeamId: $e');
    }
  }

  Future<void> _handleLookupCode() async {
    final code = _challengeCodeController.text.trim();
    if (code.isEmpty) {
      VSPFeedback.showInfo(
        context,
        Localizations.localeOf(context).languageCode == 'ar'
            ? 'يرجى إدخال كود التحدي أولاً يا كابتن'
            : 'Please enter a challenge code first',
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLookingUpCode = true);

    try {
      final res = await TeamRepository().lookupChallengeCode(code);
      if (!mounted) return;

      if (res['success'] == true && res['opponent_team_id'] != null) {
        final oppId = res['opponent_team_id'].toString();
        final oppTeam = await TeamRepository().getTeam(oppId);
        if (!mounted) return;

        if (oppTeam != null) {
          final validatedCode = (res['code']?.toString() ?? code).toUpperCase();
          setState(() {
            _selectedTeam = oppTeam;
            _appliedChallengeCode = validatedCode;
            _isLookingUpCode = false;
            _isLoadingH2H = true;
            _h2hStats = null;
          });

          // Fetch head-to-head & season repeat status if user has a team
          if (_userTeam != null) {
            final results = await Future.wait([
              TeamRepository().getHeadToHeadStats(_userTeam!.id, oppTeam.id),
              GamificationRepository.instance.getChallengeOpponentRepeatStatus(
                teamId: _userTeam!.id,
                opponentTeamId: oppTeam.id,
              ),
            ]);
            if (mounted) {
              setState(() {
                _h2hStats = results[0] as Map<String, int>;
                _repeatStatusMap[oppTeam.id] =
                    results[1]
                        as ({
                          bool isRepeat,
                          int seasonMatches,
                          num winXp,
                          num drawXp,
                          num lossXp,
                        });
                _isLoadingH2H = false;
              });
            }
          } else {
            if (mounted) setState(() => _isLoadingH2H = false);
          }

          if (mounted) {
            VSPFeedback.showSuccess(
              context,
              'تم التحقق بنجاح من الفريق المنافس: ${oppTeam.name}',
            );
          }
          return;
        }
      }

      if (!mounted) return;
      setState(() => _isLookingUpCode = false);
      final err = res['error']?.toString() ?? '';
      String errorMsg;
      if (err == 'CODE_INVALID_OR_USED') {
        errorMsg = 'كود التحدي غير صالح أو تم استخدامه مسبقاً.';
      } else if (err == 'CODE_EXPIRED') {
        errorMsg = 'كود التحدي منتهي الصلاحية.';
      } else if (err == 'CALLER_NOT_A_CAPTAIN') {
        errorMsg = 'يجب أن تكون كابتن فريق لتحدي هذا الكود.';
      } else if (err == 'CANNOT_CHALLENGE_OWN_TEAM') {
        errorMsg = 'لا يمكنك إدخال كود فريقك نفسه.';
      } else if (err == 'TEAM_NOT_FOUND') {
        errorMsg = 'تعذر العثور على الفريق التابع لهذا الكود.';
      } else {
        errorMsg = 'تعذر التحقق من كود التحدي. تأكد من الكود وأعد المحاولة.';
      }
      VSPFeedback.showError(context, errorMsg);
    } catch (e) {
      if (mounted) {
        setState(() => _isLookingUpCode = false);
        VSPFeedback.showError(context, 'حدث خطأ أثناء فحص الكود');
      }
    }
  }

  void _clearSelectedOpponent() {
    setState(() {
      _selectedTeam = null;
      _appliedChallengeCode = null;
      _h2hStats = null;
      _challengeCodeController.clear();
    });
  }

  Future<void> _showMyChallengeCodeModal() async {
    if (_userTeam == null) return;
    setState(() => _isGeneratingCode = true);

    try {
      final res = await TeamRepository().generateChallengeCode(_userTeam!.id);
      if (!mounted) return;
      setState(() => _isGeneratingCode = false);

      if (res['success'] != true || res['code'] == null) {
        final err = res['error']?.toString();
        VSPFeedback.showError(
          context,
          err == 'CAPTAIN_ONLY'
              ? 'توليد الكود متاح لكابتن الفريق فقط.'
              : 'تعذر توليد كود التحدي حالياً.',
        );
        return;
      }

      final code = res['code'].toString();
      _displayChallengeCodeBottomSheet(code);
    } catch (e) {
      if (mounted) {
        setState(() => _isGeneratingCode = false);
        VSPFeedback.showError(context, 'حدث خطأ أثناء توليد الكود');
      }
    }
  }

  void _displayChallengeCodeBottomSheet(String code) {
    final teamName = _userTeam?.name ?? 'فريقنا';
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
          VSPSpacing.lg,
          VSPSpacing.md,
          VSPSpacing.lg,
          MediaQuery.of(ctx).padding.bottom + VSPSpacing.lg,
        ),
        decoration: const BoxDecoration(
          color: VSPColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(VSPRadius.xl),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: VSPSpacing.xl),
            Container(
              padding: const EdgeInsets.all(VSPSpacing.md),
              decoration: BoxDecoration(
                color: VSPColors.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Iconsax.ticket_star_copy,
                color: VSPColors.accent,
                size: 32,
              ),
            ),
            const SizedBox(height: VSPSpacing.lg),
            Text(
              isArabic ? 'كود تحدي فريقك' : 'Team Challenge Code',
              style: const TextStyle(
                color: Colors.white,
                fontSize: VspTypeSize.section,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: VSPSpacing.xxl),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: VSPColors.background,
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(
                  color: VSPColors.accent.withValues(alpha: 0.5),
                ),
              ),
              child: SelectableText(
                code,
                style: const TextStyle(
                  color: VSPColors.accent,
                  fontSize: VspTypeSize.pageTitle,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                ),
              ),
            ),
            const SizedBox(height: VSPSpacing.xxl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: VSPColors.divider),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(VSPRadius.md),
                      ),
                    ),
                    icon: const Icon(
                      Iconsax.copy_copy,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: Text(
                      isArabic ? 'نسخ الكود' : 'Copy',
                      style: const TextStyle(color: Colors.white),
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      Navigator.pop(ctx);
                      VSPFeedback.showSuccess(
                        context,
                        isArabic ? 'تم نسخ كود التحدي' : 'Code copied',
                      );
                    },
                  ),
                ),
                const SizedBox(width: VSPSpacing.md),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VSPColors.whatsApp,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(VSPRadius.md),
                      ),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: Text(
                      isArabic ? 'مشاركة واتساب' : 'WhatsApp',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      final msg = isArabic
                          ? 'كابتن! يلا نلعب ماتش تحدي على تطبيق VSP.\nكود التحدي لفريقنا ($teamName) هو:\n$code\nادخل الكود في التطبيق واحجز الماتش ضدنا!'
                          : 'Captain! Let us play a challenge match on VSP.\nOur team code ($teamName) is:\n$code\nEnter this code in VSP app to challenge us!';
                      VSPLauncherUtils.openWhatsApp(
                        context,
                        phone: '',
                        message: msg,
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        leading: const VSPBackButton(),
        centerTitle: true,
        title: Text(
          isArabic ? 'مباراة تحدي' : 'Challenge Match',
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(VSPSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'كود التحدي' : 'Challenge code',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: VSPSpacing.xl),

                  // كرت كود فريق الكابتن الحالي للمشاركة
                  if (_userTeam != null) ...[
                    Container(
                      padding: const EdgeInsets.all(VspSpace.inset),
                      decoration: BoxDecoration(
                        color: VSPColors.accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(VSPRadius.lg),
                        border: Border.all(
                          color: VSPColors.accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(VspSpace.compact),
                            decoration: BoxDecoration(
                              color: VSPColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(VSPRadius.md),
                            ),
                            child: const Icon(
                              Iconsax.ticket_star_copy,
                              color: VSPColors.accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: VSPSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic
                                      ? 'شارك كود فريقك'
                                      : 'Share your team code',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: VspTypeSize.body,
                                  ),
                                ),
                                const SizedBox(height: VspSpace.hairline),
                                Text(
                                  isArabic
                                      ? 'شارك الكود مع الخصم ليحجز ضدكم فوراً'
                                      : 'Share with opponent to book directly',
                                  style: TextStyle(
                                    color: VSPColors.textSecondary.withValues(
                                      alpha: 0.8,
                                    ),
                                    fontSize: VspTypeSize.label,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _isGeneratingCode
                                ? null
                                : _showMyChallengeCodeModal,
                            style: TextButton.styleFrom(
                              backgroundColor: VSPColors.accent,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  VSPRadius.sm,
                                ),
                              ),
                            ),
                            child: _isGeneratingCode
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black,
                                    ),
                                  )
                                : Text(
                                    isArabic ? 'مشاركة' : 'Share',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: VspTypeSize.label,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: VSPSpacing.xl),
                  ],

                  // حقل إدخال والتحقق من كود التحدي
                  Container(
                    padding: const EdgeInsets.all(VSPSpacing.lg),
                    decoration: BoxDecoration(
                      color: VSPColors.surface,
                      borderRadius: BorderRadius.circular(VSPRadius.lg),
                      border: Border.all(
                        color: _appliedChallengeCode != null
                            ? VSPColors.accent
                            : VSPColors.divider,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Iconsax.key_copy,
                              color: VSPColors.accent,
                              size: 20,
                            ),
                            const SizedBox(width: VSPSpacing.sm),
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'أدخل كود الخصم'
                                    : 'Enter the opponent’s code',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: VspTypeSize.body,
                                ),
                              ),
                            ),
                            if (_appliedChallengeCode != null) ...[
                              const SizedBox(width: VSPSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: VSPColors.accent.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    VSPRadius.full,
                                  ),
                                ),
                                child: Text(
                                  _appliedChallengeCode!,
                                  style: const TextStyle(
                                    color: VSPColors.accent,
                                    fontSize: VspTypeSize.caption,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: VSPSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: VSPColors.background,
                                  borderRadius: BorderRadius.circular(
                                    VSPRadius.md,
                                  ),
                                  border: Border.all(color: VSPColors.divider),
                                ),
                                child: TextField(
                                  controller: _challengeCodeController,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  enabled: !_isLookingUpCode,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: VspTypeSize.subtitle,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: isArabic
                                        ? 'أدخل الكود (مثال: VSP-7K9A2)'
                                        : 'Enter code (e.g. VSP-7K9A2)',
                                    hintStyle: TextStyle(
                                      color: VSPColors.textSecondary.withValues(
                                        alpha: 0.5,
                                      ),
                                      fontSize: VspTypeSize.bodySmall,
                                      letterSpacing: 0,
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  onSubmitted: (_) => _handleLookupCode(),
                                ),
                              ),
                            ),
                            const SizedBox(width: VspSpace.compact),
                            SizedBox(
                              height: 46,
                              child: ElevatedButton(
                                onPressed: _isLookingUpCode
                                    ? null
                                    : _handleLookupCode,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: VSPColors.accent,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      VSPRadius.md,
                                    ),
                                  ),
                                ),
                                child: _isLookingUpCode
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.black,
                                        ),
                                      )
                                    : Text(
                                        isArabic ? 'تحقق' : 'Verify',
                                        style: const TextStyle(
                                          fontSize: VspTypeSize.bodySmall,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: VSPSpacing.xxl),

                  // بطاقة الفريق المعتمد بعد نجاح الكود
                  if (_selectedTeam != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isArabic ? 'الفريق المنافس' : 'Opponent team',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        TextButton.icon(
                          onPressed: _clearSelectedOpponent,
                          icon: const Icon(
                            Iconsax.refresh_copy,
                            size: 14,
                            color: VSPColors.textSecondary,
                          ),
                          label: Text(
                            isArabic ? 'تغيير الكود' : 'Change',
                            style: const TextStyle(
                              color: VSPColors.textSecondary,
                              fontSize: VspTypeSize.label,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: VSPSpacing.md),
                    _buildVerifiedTeamCard(_selectedTeam!),
                  ] else ...[
                    // إرشادات عند عدم إدخال كود بعد
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(VSPSpacing.xxl),
                      decoration: BoxDecoration(
                        color: VSPColors.surface.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(VSPRadius.lg),
                        border: Border.all(
                          color: VSPColors.divider.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Iconsax.shield_tick_copy,
                            color: VSPColors.textSecondary.withValues(
                              alpha: 0.3,
                            ),
                            size: 48,
                          ),
                          const SizedBox(height: VSPSpacing.lg),
                          Text(
                            isArabic
                                ? 'احصل على الكود من كابتن الفريق المنافس.'
                                : 'Get the code from the opponent captain.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: VSPColors.textSecondary.withValues(
                                alpha: 0.6,
                              ),
                              fontSize: VspTypeSize.bodySmall,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // زر المتابعة - مفعل حصرياً عند التحقق من الكود والفريق
          Container(
            padding: const EdgeInsets.all(VSPSpacing.lg),
            decoration: const BoxDecoration(
              color: VSPColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(VSPRadius.xl),
                topRight: Radius.circular(VSPRadius.xl),
              ),
              boxShadow: [VSPShadow.subtle],
            ),
            child: SafeArea(
              child: PrimaryButton(
                text: AppLocalizations.of(context)!.continueButton,
                onPressed:
                    (_selectedTeam == null || _appliedChallengeCode == null)
                    ? null
                    : () async {
                        // Server-side FairPlay is authoritative, but show quick user feedback if ineligible
                        if (!ChallengeTeamService.isFairPlayEligible(
                          _selectedTeam,
                        )) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppLocalizations.of(
                                    context,
                                  )!.fairPlayBannedError,
                                ),
                                backgroundColor: VSPColors.error,
                              ),
                            );
                          }
                          return;
                        }

                        final auth = Provider.of<app_auth.AuthProvider>(
                          context,
                          listen: false,
                        );
                        final uid = auth.currentUser?.uid;
                        if (uid != null) {
                          final team = await TeamRepository().getUserTeam(uid);
                          if (team != null) {
                            if (!ChallengeTeamService.isFairPlayEligible(
                              team,
                            )) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppLocalizations.of(
                                        context,
                                      )!.fairPlayBannedError,
                                    ),
                                    backgroundColor: VSPColors.error,
                                  ),
                                );
                              }
                              return;
                            }
                            if (context.mounted) {
                              context.read<BookingProvider>().updateDraft(
                                opponentTeamId: _selectedTeam!.id,
                                opponentTeamName: _selectedTeam!.name,
                                playerTeamId: team.id,
                                playerTeamName: team.name,
                                challengeCode: _appliedChallengeCode,
                              );
                            }
                          }
                        } else if (context.mounted) {
                          context.read<BookingProvider>().updateDraft(
                            opponentTeamId: _selectedTeam!.id,
                            opponentTeamName: _selectedTeam!.name,
                            challengeCode: _appliedChallengeCode,
                          );
                        }

                        if (!context.mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BookingConfirmationScreen(
                              stadium: widget.stadium,
                              bookingType: widget.bookingType,
                              opponentTeam: _selectedTeam,
                            ),
                          ),
                        );
                      },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifiedTeamCard(Team team) {
    _fetchRepeatStatusForTeam(team.id);

    return ChallengeTeamCard(
      team: team,
      isSelected: true,
      isLoadingH2H: _isLoadingH2H,
      h2hStats: _h2hStats,
      repeatStatus: _repeatStatusMap[team.id],
      onTap: () {},
    );
  }
}
