import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/repositories/booking/challenge_result_receipt.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../data/models.dart';
import '../challenge_result_breakdown_dialog.dart';
import '../match_result_modal.dart';

/// يعرض نافذة منبثقة لإدخال نتيجة المباراة بعد انتهائها (للكابتن الأول)
void showPostMatchAddResultDialog(
  BuildContext context,
  Booking booking,
  String userId, {
  String? submittingTeamId,
}) {
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final resolvedTeamId = (submittingTeamId != null && submittingTeamId.isNotEmpty)
      ? submittingTeamId
      : (booking.playerTeamId ?? '');
  if (resolvedTeamId.isEmpty) return;

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: VSPColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.xl)),
        title: Column(
          children: [
            const Icon(Iconsax.cup_copy, color: VSPColors.warning, size: 36),
            const SizedBox(height: VSPSpacing.sm),
            Text(
              isArabic ? 'انتهت مباراتك' : 'Match Completed',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.section),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isArabic
                  ? 'انتهت مباراتك في ملعب "${booking.stadiumName}". اختر نتيجة المباراة لتحديث ترتيب فريقك بالدوري:'
                  : 'Your match at "${booking.stadiumName}" has ended. Select outcome to update your team league rank:',
              style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall, height: 1.4),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: VSPSpacing.lg),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: VSPColors.accent,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (resultContext) => MatchResultModal(
                    booking: booking,
                    submittingTeamId: resolvedTeamId,
                    onConfirm: (outcome, rating, review) async {
                      await _submitChallengeResult(
                        context, booking, resolvedTeamId, outcome,
                        rating: rating, review: review, resultContext: resultContext,
                      );
                    },
                  ),
                );
              },
              child: Text(
                isArabic ? 'تسجيل نتيجة المباراة الآن' : 'Enter Match Result Now',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: VSPSpacing.sm),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                isArabic ? 'تخطي للوقت الحالي' : 'Skip for now',
                style: const TextStyle(color: VSPColors.textSecondary),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// يعرض نافذة منبثقة لتأكيد أو الاعتراض على نتيجة المباراة المسجلة (للكابتن الخصم)
void showPostMatchConfirmResultDialog(
  BuildContext context,
  Booking booking,
  String userId, {
  String? teamId,
}) {
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final pending = booking.pendingOutcome;
  final currentTeamId = (teamId != null && teamId.isNotEmpty)
      ? teamId
      : (booking.resultSubmittedByTeamId == booking.playerTeamId
          ? (booking.opponentTeamId ?? '')
          : (booking.playerTeamId ?? ''));
  if (currentTeamId.isEmpty || pending == null) return;
  final isHome = currentTeamId == booking.playerTeamId;

  String claimText;
  MatchOutcome agreeOutcome;

  if (pending == MatchOutcome.draw) {
    claimText = isArabic ? 'أدخل كابتن الخصم أن المباراة انتهت بالتعادل ' : 'Opponent reported a DRAW ';
    agreeOutcome = MatchOutcome.draw;
  } else if ((pending == MatchOutcome.homeWin && !isHome) || (pending == MatchOutcome.awayWin && isHome)) {
    claimText = isArabic ? 'أدخل كابتن الخصم أن فريقه فاز بالمباراة ' : 'Opponent reported THEY WON ';
    agreeOutcome = pending;
  } else {
    claimText = isArabic ? 'أدخل كابتن الخصم أن فريقك هو الفائز ' : 'Opponent reported YOU WON ';
    agreeOutcome = pending;
  }

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: VSPColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.xl)),
        title: Column(
          children: [
            const Icon(Iconsax.notification_copy, color: VSPColors.accent, size: 36),
            const SizedBox(height: VSPSpacing.sm),
            Text(
              isArabic ? 'تأكيد نتيجة مباراة التحدي ' : 'Confirm Challenge Match Result ',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.section),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              claimText,
              style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.body, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: VspSpace.tight),
            Text(
              isArabic ? 'ملعب: ${booking.stadiumName}' : 'Pitch: ${booking.stadiumName}',
              style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
            ),
            const SizedBox(height: VSPSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VSPColors.accent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _submitChallengeResult(context, booking, currentTeamId, agreeOutcome);
                    },
                    child: Text(
                      isArabic ? ' تأكيد النتيجة' : ' Confirm',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: VspTypeSize.label),
                    ),
                  ),
                ),
                const SizedBox(width: VSPSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VSPColors.error,
                      side: const BorderSide(color: VSPColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      showDialog(
                        context: context,
                        builder: (resultContext) => MatchResultModal(
                          booking: booking,
                          submittingTeamId: currentTeamId,
                          onConfirm: (outcome, rating, review) async {
                            await _submitChallengeResult(
                              context, booking, currentTeamId, outcome,
                              rating: rating, review: review, resultContext: resultContext,
                            );
                          },
                        ),
                      );
                    },
                    child: Text(
                      isArabic ? 'سجّل نتيجتك' : 'Enter your result',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: VspTypeSize.label),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: VspSpace.tight),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isArabic ? 'تأجيل' : 'Later', style: const TextStyle(color: VSPColors.textSecondary)),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> _submitChallengeResult(
  BuildContext context,
  Booking booking,
  String teamId,
  MatchOutcome outcome, {
  double? rating,
  String? review,
  BuildContext? resultContext,
}) async {
  if (!context.mounted) return;
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  final provider = context.read<BookingProvider>();
  final ok = await provider.submitMatchResult(
    bookingId: booking.id, teamId: teamId, outcome: outcome, rating: rating, review: review,
  );
  if (!context.mounted) return;
  if (!ok) {
    VSPFeedback.showError(
      context,
      ar ? 'تعذّر تسجيل النتيجة. حدّث الحجز وحاول تاني.' : 'Could not record the result. Refresh the booking and try again.',
    );
    return;
  }
  if (resultContext != null && resultContext.mounted && ModalRoute.of(resultContext)?.isCurrent == true) {
    Navigator.of(resultContext).pop();
  }
  final receipt = provider.challengeResultFor(booking.id, teamId);
  switch (receipt?.state) {
    case ChallengeResultState.confirmed:
      final summary = receipt?.summary;
      if (summary != null) {
        await showChallengeResultBreakdownDialog(context, summary: summary, teamId: teamId);
      } else {
        VSPFeedback.showSuccess(context, ar ? 'تم اعتماد النتيجة.' : 'Result confirmed.');
      }
    case ChallengeResultState.mismatch:
      VSPFeedback.showInfo(context, ar
          ? 'النتيجتان مختلفتان. في انتظار التطابق، ولم تُضف نقاط.'
          : 'The results differ. Waiting for them to match; no points were added.');
    case ChallengeResultState.awaitingOpponent:
      VSPFeedback.showInfo(context, ar
          ? 'تم تسجيل نتيجتك. في انتظار تطابق النتيجتين.'
          : 'Your result was recorded. Waiting for matching results.');
    case null:
      VSPFeedback.showInfo(context, ar
          ? 'حدّث صفحة الحجز للتأكد من حالة النتيجة.'
          : 'Refresh the booking to check the result status.');
  }
}
