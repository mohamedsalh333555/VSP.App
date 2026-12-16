import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../shared/widgets/primary_button.dart';

Future<void> showTeamMatchupInviteModal(
  BuildContext context,
  String code, {
  DateTime? expiresAt,
}) async {
  if (code.trim().isEmpty) return;
  await showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final language = Localizations.localeOf(ctx).languageCode;
      final ar = language == 'ar';
      final expires = expiresAt?.toLocal();
      return Container(
        decoration: const BoxDecoration(
          color: VSPColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(VSPRadius.xl),
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            VSPSpacing.xl,
            VSPSpacing.xl,
            VSPSpacing.xl,
            MediaQuery.viewPaddingOf(ctx).bottom + VSPSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VSPColors.borderLight,
                    borderRadius: BorderRadius.circular(VspCorner.track),
                  ),
                ),
              ),
              const SizedBox(height: VSPSpacing.lg),
              const Icon(Iconsax.key_copy, color: VSPColors.accent, size: 40),
              const SizedBox(height: VSPSpacing.md),
              Text(
                ar ? 'كود دعوة المواجهة' : 'Team match invitation code',
                style: const TextStyle(
                  color: VSPColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: VspTypeSize.section,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: VspSpace.tight),
              Text(
                ar
                    ? 'شارك الكود مع كابتن الفريق المنافس.'
                    : 'Share this code with the other team’s captain.',
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.bodySmall,
                ),
                textAlign: TextAlign.center,
              ),
              if (expires != null) ...[
                const SizedBox(height: VspSpace.tight),
                Text(
                  '${ar ? 'صالح لحد' : 'Expires'} ${AppDateFormatter.formatDayMonth(expires, language)} · ${AppDateFormatter.formatTime(expires, language)}',
                  style: const TextStyle(color: VSPColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: VSPSpacing.lg),
              Container(
                padding: const EdgeInsets.all(VSPSpacing.md),
                decoration: BoxDecoration(
                  color: VSPColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(VSPRadius.md),
                  border: Border.all(color: VSPColors.accent),
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: VSPSpacing.sm,
                  children: [
                    Text(
                      code,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: VSPColors.accent,
                        fontSize: VspTypeSize.hero,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 3,
                      ),
                    ),
                    IconButton(
                      tooltip: ar ? 'نسخ الكود' : 'Copy invitation code',
                      icon: const Icon(
                        Iconsax.copy_copy,
                        color: VSPColors.textPrimary,
                      ),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (ctx.mounted) {
                          VSPFeedback.showSuccess(
                            ctx,
                            ar ? 'تم نسخ الكود.' : 'Code copied.',
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: VSPSpacing.lg),
              PrimaryButton(
                text: ar ? 'تم' : 'Done',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      );
    },
  );
}
