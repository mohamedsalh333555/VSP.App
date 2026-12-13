import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../shared/widgets/vsp_back_button.dart';

class TermsAndPrivacyScreen extends StatelessWidget {
  const TermsAndPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isOwner = context.select<AuthProvider, bool>((a) => a.isOwner);

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        leading: const VSPBackButton(),
        centerTitle: true,
        title: Text(
          isOwner
              ? (isArabic ? 'شروط وسياسة أصحاب الملاعب' : 'Stadium Owner Policy & Terms')
              : (isArabic ? 'الشروط والأحكام وسياسة الخصوصية' : 'Terms of Service & Privacy Policy'),
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(VSPSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Badge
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
                  Text(
                    isOwner
                        ? (isArabic ? 'اتفاقية تشغيل وحماية أصحاب الملاعب' : 'Stadium Operator & Data Agreement')
                        : (isArabic ? 'اتفاقية الاستخدام وحماية البيانات' : 'Terms of Use & Data Agreement'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.subtitle),
                  ),
                  const SizedBox(height: VSPSpacing.xs),
                  Text(
                    isArabic
                        ? 'معلومات الشروط والخصوصية وحماية البيانات'
                        : 'Terms, privacy and data protection information',
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                  ),
                ],
              ),
            ),

            const SizedBox(height: VSPSpacing.lg),

            if (isOwner) ...[
              // Section 1: Stadium Operation Terms
              _buildSectionCard(
                context,
                title: isArabic ? '1. شروط وإلتزامات تشغيل الملاعب والأهلية' : '1. Stadium Operations & Age Eligibility',
                content: isArabic
                    ? '• يلتزم صاحب الملعب بدقة بيانات الملعب والمعلومات المعروضة، وتجهيز الإضاءة والمرافق في المواعيد المحجوزة للاعبين دون أي تأخير أو تغيير في السعر المتفق عليه. تضمن المنصة تنظيم الحجوزات بدقة ومنع التضارب.\n• يُشترط ألا يقل عمر صاحب حساب المالك عن 18 عاماً لاستخدام المنصة، وألا يقل عمر المفوض بالتوقيع على التعاقدات التجارية للمنشأة عن 21 عاماً وفقاً للأهلية القانونية الكاملة بموجب القانون المصري.'
                    : '• Stadium owners must guarantee pitch readiness, lighting, and amenities for confirmed slots without rate changes or delays. VSP ensures technical dispatching to prevent slot conflicts.\n• Account holders must be at least 18 years of age to use the platform, while authorized signatories for commercial venue agreements must be at least 21 years of age with full legal capacity.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 2: Online Payments & Payout Settlement Policy
              _buildSectionCard(
                context,
                title: isArabic ? '2. سياسة الدفع الإلكتروني والعمولة وتسوية الأرباح' : '2. Online Payment, Commission & Payout Policy',
                content: isArabic
                    ? 'تتم جميع الحجوزات الجديدة عبر التطبيق بالدفع الإلكتروني الكامل 100% في عملية واحدة عبر بوابة Paymob المعتمدة. تُحتسب عمولة المنصة بنسبة 5% تُضاف على اللاعب و5% تُخصم من مستحق صاحب الملعب من سعر الملعب الأساسي (مثلاً: حجز بـ 100 ج.م يصبح مستحق المالك الصافي منه 95 ج.م)، ولا تُخصم رسوم بوابة الدفع الخاصة بدفعة اللاعب من مستحق المالك. تُتاح المستحقات للسحب بعد انتهاء موعد الحجز وتُصرف عبر إنستاباي أو المحافظ الإلكترونية أو التحويل البنكي وفق جدول التسويات المعتمد.'
                    : 'All new app bookings are 100% paid online in a single transaction via Paymob. Platform commission is 5% added to the player and 5% deducted from the owner base pitch price (e.g. a 100 EGP booking yields 95 EGP net to the owner). Player gateway processing fees are never deducted from owner earnings. Earnings become withdrawable after match completion via InstaPay, Mobile Wallet, or Bank Transfer.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 3: Sudden Cancellation Prohibition
              _buildSectionCard(
                context,
                title: isArabic ? '3. سياسة منع الإلغاء المفاجئ' : '3. Cancellation & Commitment Policy',
                content: isArabic
                    ? 'يُحظر على صاحب الملعب إلغاء أي حجز مؤكد إلا في حالات القوة القاهرة المثبتة، مع الالتزام بإخطار الحاجز وإعادة كامل المبالغ المدفوعة إليه فوراً دون أي اقتطاع.'
                    : 'Owners are prohibited from cancelling confirmed bookings except in proven force majeure cases, with mandatory immediate full refund to the customer.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 4: Tournament & Dispute Integrity
              _buildSectionCard(
                context,
                title: isArabic ? '4. نزاهة البطولات والجوائز وحظر المراهنات' : '4. Tournament Integrity & Anti-Wagering Policy',
                content: isArabic
                    ? 'يلتزم المالك بإدارة البطولات والتحديات المعروضة على ملعبه بنزاهة تامة وفقاً لقواعد المهارة الرياضية وتكافؤ الفرص، وتأكيد النتائج وتسليم الجوائز المعلنة للفرق الفائزة دون تأخير. رسوم الاشتراك مخصصة حصرياً لتغطية تكاليف التنظيم والتشغيل، والجوائز برعاية VSP والجهات الراعية، مع الحظر التام والمطلق لأي رهان أو مقامرة.'
                    : 'Owners hosting tournaments commit to fair refereeing, adhering to skill-based brackets, and promptly distributing announced prizes. Entry fees strictly cover operational expenses; awards are sponsored by VSP and partners with an absolute ban on wagering.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 5: Privacy & Player Data Protection
              _buildSectionCard(
                context,
                title: isArabic ? '5. سياسة حماية بيانات اللاعبين (PDPL 2020)' : '5. Player Privacy & Data Protection',
                content: isArabic
                    ? 'وفقاً لقانون حماية البيانات الشخصية المصري (PDPL 2020)، يلتزم المالك بالحفاظ على سرية وخصوصية الحاجزين وعدم استخدام أو استغلال بيانات الاتصال الخاصة باللاعبين في أي أغراض تسويقية أو خارج نطاق تنظيم المباريات.'
                    : 'Under Egyptian Law PDPL 2020, owners agree to keep player contact information strictly confidential and use it solely for match coordination.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 6: Jurisdiction
              _buildSectionCard(
                context,
                title: isArabic ? '6. القانون الواجب التطبيق والاختصاص القضائي' : '6. Governing Law & Jurisdiction',
                content: isArabic
                    ? 'تخضع هذه الشروط وكافة المعاملات الناتجة عنها وتُفسر وفقاً لقوانين جمهورية مصر العربية، وتختص محاكم أسوان بنظر أي نزاع قضائي قد ينشأ بخصوص هذه الاتفاقية.'
                    : 'These terms and all resulting transactions are governed by the laws of the Arab Republic of Egypt. The courts of Aswan hold exclusive jurisdiction over any legal disputes.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 7: Contact Info
              _buildSectionCard(
                context,
                title: isArabic ? '7. بيانات المقر والتواصل الرسمي' : '7. Official Headquarters & Contact',
                content: isArabic
                    ? '• المقر الرئيسي: أسوان، جمهورية مصر العربية.\n• البريد الإلكتروني الرسمي: vspapp.eg@gmail.com\n• الدعم الفني وخدمة العملاء: +201100229462 (متاح عبر WhatsApp).'
                    : '• Headquarters: Aswan, Arab Republic of Egypt.\n• Official Email: vspapp.eg@gmail.com\n• Customer Support: +201100229462 (available via WhatsApp).',
              ),
            ] else ...[
              // Player Terms
              _buildSectionCard(
                context,
                title: isArabic ? '1. طبيعة المنصة وشروط الأهلية' : '1. Platform Services & Eligibility',
                content: isArabic
                    ? '• تُعد منصة VSP وسيطاً تقنياً لتنظيم وتسهيل حجز ملاعب كرة القدم والمباريات التنافسية.\n• يُشترط ألا يقل عمر المستخدم (اللاعب أو مالك الملعب) عن 18 عاماً لاستخدام المنصة وإجراء الحجوزات والمدفوعات الإلكترونية، و21 عاماً للتعاقد التجاري كمفوض عن منشأة رياضية.\n• يلتزم اللاعبون بالحضور في الموعد المحدد والتحلي بالأخلاق والروح الرياضية واحترام منشآت ومرافق الملعب المضيف.'
                    : '• VSP operates as a digital platform facilitating pitch bookings and competitive matches.\n• Users (players and venue owners) must be at least 18 years of age to use the platform and make online bookings (and 21 years of age to execute commercial venue agreements).\n• Players must arrive on time and uphold sportsmanship and respect facility amenities.',
              ),

              const SizedBox(height: VSPSpacing.md),

              _buildSectionCard(
                context,
                title: isArabic ? '2. سياسة الإلغاء والاسترداد المالي (Paymob)' : '2. Cancellation & Paymob Refund Policy',
                content: isArabic
                    ? '• الإلغاء المبكر (أكثر من 6 ساعات قبل المباراة): استرداد مالي كامل (100%) يتم استرجاعه تلقائياً لنفس وسيلة الدفع الأصلية عبر بوابة Paymob مباشرة.\n• البطولات الرياضية: يُسمح بالإلغاء واسترداد رسوم الاشتراك بالكامل قبل انطلاق البطولة بيومين (48 ساعة) وقبل إجراء القرعة الرسمية.\n• مهلة الـ 20 دقيقة الأولى: عند إلغاء الحجز خلال أول 20 دقيقة من إتمامه وسداده، يُسترد المبلغ مخصوماً منه المصاريف الإدارية والتشغيلية غير المستردة (رسوم بوابة الدفع الإلكتروني).\n• مدة الاسترداد ونافذة الـ 90 يوماً: يستغرق ظهور المبلغ في الحساب من 3 إلى 7 أيام عمل وفقاً لدورة المقاصة بالبنك المصدر (شريطة تقديم طلب الاسترداد خلال 90 يوماً كحد أقصى من تاريخ العملية وفقاً لسياسة Paymob).\n• الإلغاء المتأخر (أقل من 6 ساعات) أو عدم الحضور (No-Show) لا يمنح الحق في استرداد المبالغ المدفوعة.'
                    : '• Early Cancellation (over 6 hours prior to match): Full 100% refund processed automatically back to the original payment method via Paymob.\n• Tournaments: Full refund when withdrawing at least 48 hours prior to kickoff and before the official bracket draw.\n• 20-Minute Grace Window: Cancellations within the first 20 minutes of booking are refunded minus non-refundable gateway processing fees.\n• Bank Settlement & 90-Day Window: Refunds reflect within 3-7 business days per issuer clearing cycles (provided refund requests are initiated within a 90-day maximum window per Paymob policy).\n• Late cancellations or no-shows forfeit refunds.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 3: Fees & Pricing Transparency
              _buildSectionCard(
                context,
                title: isArabic ? '3. أمان المدفوعات والشفافية والعمولة (Paymob)' : '3. Payment Security, Fees & Transparency (Paymob)',
                content: isArabic
                    ? '• تتم كافة الحجوزات الجديدة بالدفع الإلكتروني الكامل 100% في عملية واحدة (لا يوجد دفع نقدي أو تقسيم مدفوعات على التجميعي) عبر بوابة Paymob المعتمدة وفق معايير PCI-DSS، ولا نقوم بحفظ أرقام البطاقات أو رموز CVV.\n• هيكل العمولة والرسوم: يُضاف على اللاعب 5% عمولة منصة VSP فوق سعر الملعب الأساسي + رسوم التحصيل الإلكتروني لبوابة Paymob (والتي قد تختلف حسب وسيلة الدفع أو نوع البطاقة)، ويُعرض الإجمالي النهائي بوضوح قبل الموافقة على الدفع.\n• تُخصم عمولة VSP على المالك (5%) من مستحقه من سعر الملعب الأساسي.'
                    : '• All new bookings are 100% paid online in a single transaction (no cash or split-payment in collective matches) via PCI-DSS compliant Paymob rails; we never store card numbers or CVVs.\n• Fee Structure: Players pay base pitch price + 5% VSP platform fee + applicable Paymob processing fees (which may vary by payment method or card origin), with the final total shown clearly before checkout approval.\n• A separate 5% VSP commission is deducted from the owner payout.',
              ),

              const SizedBox(height: VSPSpacing.md),

              _buildSectionCard(
                context,
                title: isArabic ? '4. نزاهة البطولات والتحديات ومنع المراهنات' : '4. Tournament Integrity & Anti-Wagering Policy',
                content: isArabic
                    ? '• بطولات كروية تنافسية بالكامل على أساس المهارة والأداء الرياضي. رسوم الاشتراك تُستخدم حصرياً لتغطية تكاليف تنظيم البطولة. الجوائز والكؤوس مقدَّمة من VSP والجهات الراعية للبطولة، وليست ممولة من رسوم اشتراك الفرق المتنافسة.\n• حظر تام للرهانات والمقامرة: نظام التحديات والترتيب الشهري وXP الموسم هو نظام تقني لقياس المهارة الرياضية فقط؛ يُحظر حظراً قاطعاً استخدام المنصة لأي مراهنات مالية أو مقامرة، وأي مخالفة تؤدي للحظر النهائي والمساءلة القانونية.\n• يلتزم كباتن الفرق بإدخال النتائج الحقيقية بعد المباراة بنزاهة وشفافية.'
                    : '• Purely skill-based competitive sports tournaments. Entry fees are utilized exclusively to cover operational costs. Trophies and prizes are sponsored by VSP and official partners and are not funded by competitor fees.\n• Strict Anti-Wagering Ban: The challenge, monthly standings, and season XP system measures athletic skill only; monetary betting or gambling is strictly prohibited and results in permanent ban and legal liability.\n• Team captains must submit truthful, verified match results.',
              ),

              const SizedBox(height: VSPSpacing.md),

              _buildSectionCard(
                context,
                title: isArabic ? '5. قواعد الفرق وحقوق الخصوصية وحذف الحساب' : '5. Team Rules, Privacy & Account Erasure',
                content: isArabic
                    ? '• الحد الأقصى لقائمة الفريق هو 12 لاعباً، ويحق للاعب الانضمام إلى 3 فرق كحد أقصى.\n• نحن لا نبيع أو نؤجر بياناتك الشخصية لأي طرف ثالث نهائياً.\n• يحق لك في أي وقت تعديل بياناتك أو طلب حذف حسابك وكافة سجلاتك نهائياً من داخل التطبيق عبر: (الملف الشخصي -> حذف الحساب) أو بمراسلة فريق الدعم الفني.'
                    : '• Max 12 players per team roster, and players can join up to 3 teams.\n• We never sell or lease personal data to third parties.\n• You have the right to edit data or request permanent account deletion via Profile -> Delete Account or contacting support.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 6: Jurisdiction
              _buildSectionCard(
                context,
                title: isArabic ? '6. القانون الواجب التطبيق والاختصاص القضائي' : '6. Governing Law & Jurisdiction',
                content: isArabic
                    ? 'تخضع هذه الشروط وكافة المعاملات الناتجة عنها وتُفسر وفقاً لقوانين جمهورية مصر العربية، وتختص محاكم أسوان بنظر أي نزاع قضائي قد ينشأ بخصوص هذه الاتفاقية.'
                    : 'These terms and all resulting transactions are governed by the laws of the Arab Republic of Egypt. The courts of Aswan hold exclusive jurisdiction over any legal disputes.',
              ),

              const SizedBox(height: VSPSpacing.md),

              // Section 7: Contact Info
              _buildSectionCard(
                context,
                title: isArabic ? '7. بيانات المقر والتواصل الرسمي' : '7. Official Headquarters & Contact',
                content: isArabic
                    ? '• المقر الرئيسي: أسوان، جمهورية مصر العربية.\n• البريد الإلكتروني الرسمي: vspapp.eg@gmail.com\n• الدعم الفني وخدمة العملاء: +201100229462 (متاح عبر WhatsApp).'
                    : '• Headquarters: Aswan, Arab Republic of Egypt.\n• Official Email: vspapp.eg@gmail.com\n• Customer Support: +201100229462 (available via WhatsApp).',
              ),
            ],

            const SizedBox(height: VSPSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.body),
          ),
          const SizedBox(height: VspSpace.compact),
          Text(
            content,
            style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall, height: 1.6),
          ),
        ],
      ),
    );
  }
}
