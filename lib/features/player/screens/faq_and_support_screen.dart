import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../../../core/repositories/app_settings_repository.dart';
import '../../../core/utils/vsp_launcher_utils.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../core/utils/app_error_handler.dart';
import '../../../core/services/support_service.dart';
import '../../../l10n/app_localizations.dart';

class FAQAndSupportScreen extends StatefulWidget {
  const FAQAndSupportScreen({super.key});

  @override
  State<FAQAndSupportScreen> createState() => _FAQAndSupportScreenState();
}

class _FAQAndSupportScreenState extends State<FAQAndSupportScreen> {
  Future<void> _launchWhatsApp() async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final message = isArabic 
        ? 'أهلاً دعم VSP، أحتاج مساعدة بشأن التطبيق/الحجوزات.' 
        : 'Hi VSP Support, I need help regarding the app/bookings.';
    try {
      final settings = await AppSettingsRepository().getSettings();
      if (!mounted) return;
      final phone = settings.whatsappNumber.isNotEmpty ? settings.whatsappNumber : settings.supportPhone;
      if (phone.isEmpty) {
        if (mounted) {
          VSPFeedback.showError(
            context,
            isArabic ? 'بيانات التواصل مع الدعم الفني غير متوفرة حالياً' : 'Support contact is not configured yet',
          );
        }
        return;
      }
      await VSPLauncherUtils.openWhatsApp(context, phone: phone, message: message);
    } catch (e) {
      if (mounted) VSPFeedback.showError(context, AppErrorHandler.formatError(e, isArabic: isArabic));
    }
  }

  Future<void> _launchPhoneCall() async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    try {
      final settings = await AppSettingsRepository().getSettings();
      if (!mounted) return;
      final phone = settings.supportPhone;
      if (phone.isEmpty) {
        if (mounted) {
          VSPFeedback.showError(
            context,
            isArabic ? 'بيانات التواصل مع الدعم الفني غير متوفرة حالياً' : 'Support contact is not configured yet',
          );
        }
        return;
      }
      await VSPLauncherUtils.makePhoneCall(context, phone);
    } catch (e) {
      if (mounted) VSPFeedback.showError(context, AppErrorHandler.formatError(e, isArabic: isArabic));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isOwner = context.select<AuthProvider, bool>((a) => a.isOwner);
    final stackContactActions = MediaQuery.sizeOf(context).width < 380 &&
        MediaQuery.textScalerOf(context).scale(14) > 18;

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        leading: const VSPBackButton(),
        centerTitle: true,
        title: Text(
          isOwner ? l10n.supportOwnerPageTitle : l10n.supportPlayerPageTitle,
          style: Theme.of(context).textTheme.titleLarge,
          maxLines: 2,
          textAlign: TextAlign.center,
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(VSPSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Support Contact Cards Banner
            Container(
              padding: const EdgeInsets.all(VSPSpacing.md),
              decoration: BoxDecoration(
                color: VSPColors.surface,
                borderRadius: BorderRadius.circular(VSPRadius.xl),
                border: Border.all(color: VSPColors.accent.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Iconsax.headphones_copy, color: VSPColors.accent, size: 22),
                      const SizedBox(width: VSPSpacing.sm),
                      Expanded(
                        child: Text(
                          isOwner ? l10n.supportOwnerDirectTitle : l10n.supportPlayerDirectTitle,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.subtitle),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: VspSpace.inset),
                  Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => SupportService().openSupport(context),
                          icon: const Icon(Iconsax.messages_3_copy, size: 16, color: Colors.black),
                          label: Text(
                            l10n.supportInAppButton,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: VspTypeSize.bodySmall, color: Colors.black),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: VSPColors.accent,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
                            elevation: 0,
                          ),
                        ),
                      ),
                      const SizedBox(height: VspSpace.compact),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final whatsapp = OutlinedButton.icon(
                            onPressed: _launchWhatsApp,
                            icon: const Icon(Iconsax.message_text_1_copy, size: 16),
                            label: Text(l10n.supportWhatsAppButton),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: VSPColors.textPrimary,
                              side: const BorderSide(color: VSPColors.divider),
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            ),
                          );
                          final call = OutlinedButton(
                            onPressed: _launchPhoneCall,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: VSPColors.textPrimary,
                              side: const BorderSide(color: VSPColors.divider),
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                            ),
                            child: Text(l10n.supportCallButton, textAlign: TextAlign.center),
                          );
                          if (stackContactActions || constraints.maxWidth < 230) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [whatsapp, const SizedBox(height: VspSpace.compact), call],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: whatsapp),
                              const SizedBox(width: VspSpace.compact),
                              Expanded(child: call),
                            ],
                          );
                        },
                      ),
                    ],
                  ),

                ],
              ),
            ),

            const SizedBox(height: VSPSpacing.lg),

            Text(
              isOwner ? l10n.supportOwnerFaqHeading : l10n.supportPlayerFaqHeading,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: VSPSpacing.sm),

            if (isOwner) ...[
              _buildFAQTile(question: l10n.ownerFaq1_q, answer: l10n.ownerFaq1_a),
              _buildFAQTile(question: l10n.ownerFaq2_q, answer: l10n.ownerFaq2_a),
              _buildFAQTile(question: l10n.ownerFaq3_q, answer: l10n.ownerFaq3_a),
              _buildFAQTile(question: l10n.ownerFaq4_q, answer: l10n.ownerFaq4_a),
              _buildFAQTile(question: l10n.ownerFaq5_q, answer: l10n.ownerFaq5_a),
              _buildFAQTile(question: l10n.ownerFaq6_q, answer: l10n.ownerFaq6_a),
            ] else ...[
              _buildFAQTile(question: l10n.faq1_q, answer: l10n.faq1_a),
              _buildFAQTile(question: l10n.faq2_q, answer: l10n.faq2_a),
              _buildFAQTile(question: l10n.faq3_q, answer: l10n.faq3_a),
              _buildFAQTile(question: l10n.faq4_q, answer: l10n.faq4_a),
              _buildFAQTile(question: l10n.faq5_q, answer: l10n.faq5_a),
            ],

            const SizedBox(height: VSPSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQTile({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider.withValues(alpha: 0.5)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.lg)),
          collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.lg)),
          iconColor: VSPColors.accent,
          collapsedIconColor: VSPColors.textSecondary,
          title: Text(
            question,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.body),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                answer,
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
