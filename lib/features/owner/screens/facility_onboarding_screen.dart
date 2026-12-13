import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/repositories/stadium_repository.dart';
import '../../../core/repositories/user_repository.dart';
import '../../../core/services/logger_service.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../data/models.dart';
import 'add_stadium_wizard.dart';
import '../services/facility_onboarding_service.dart';
import '../../../shared/widgets/stadium_card.dart';

class FacilityOnboardingScreen extends StatefulWidget {
 const FacilityOnboardingScreen({super.key});

 @override
 State<FacilityOnboardingScreen> createState() => _FacilityOnboardingScreenState();
}

class _FacilityOnboardingScreenState extends State<FacilityOnboardingScreen> {
  Stream<List<Stadium>>? _stadiumsStream;
  String? _cachedUid;

  Stream<List<Stadium>> _getStadiumsStream(String uid) {
    if (_stadiumsStream != null && _cachedUid == uid) {
      return _stadiumsStream!;
    }
    _cachedUid = uid;
    _stadiumsStream = StadiumRepository().getOwnerStadiums(uid);
    return _stadiumsStream!;
  }

  /// يفتح Wizard إضافة ملعب — مفيش قيود اشتراك
  Future<void> _onAddAnotherStadium(
    BuildContext context,
    List<Stadium> stadiums,
    bool isAr,
  ) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.userModel;
    if (user == null) return;

    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddStadiumWizard()),
    );
  }

  double _calculateOnboardingProgress(Stadium? stadium) {
    if (stadium == null) return 0.0;
    final steps = [
      stadium.name.trim().isNotEmpty,
      stadium.images.isNotEmpty || stadium.imageUrl.isNotEmpty,
      stadium.openingTime.trim().isNotEmpty,
      stadium.pricePerHour > 0,
      stadium.location.trim().isNotEmpty || stadium.address.trim().isNotEmpty,
      (stadium.contractUrl != null && stadium.contractUrl!.isNotEmpty) ||
          (stadium.ownerIdUrl != null && stadium.ownerIdUrl!.isNotEmpty),
    ];
    final completed = steps.where((s) => s).length;
    return steps.isEmpty ? 0.0 : (completed / steps.length).clamp(0.0, 1.0);
  }

 @override
 Widget build(BuildContext context) {
 final authProvider = Provider.of<AuthProvider>(context, listen: false);
 final uid = authProvider.userModel?.uid ?? authProvider.currentUser?.id ?? '';
 final isAr = Localizations.localeOf(context).languageCode == 'ar';

 return VSPScaffold(
 backgroundColor: VSPColors.background,
 body: SafeArea(
        child: StreamBuilder<List<Stadium>>(
          stream: _getStadiumsStream(uid),
          builder: (context, snapshot) {
 if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
 return const Center(child: CircularProgressIndicator(color: VSPColors.accent));
 }
 if (snapshot.hasError) {
 VSPLogger.w('FacilityOnboardingScreen stream notice (gracefully handled): ${snapshot.error}');
 }
 final stadiums = snapshot.data ?? [];
 final hasStadiums = stadiums.isNotEmpty;

 if (!hasStadiums) {
 return Padding(
 padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
 child: Column(
 children: [
 const Spacer(),
 Text(
 isAr ? 'ستظهر جميع ملاعبك هنا.' : 'All your stadiums will appear here.',
 textAlign: TextAlign.center,
 style: Theme.of(context).textTheme.displaySmall?.copyWith(
 color: VSPColors.textPrimary, fontWeight: FontWeight.w900, fontSize: VspTypeSize.pageTitle,
 ),
 ),
 const SizedBox(height: VSPSpacing.md),
 Text(
 isAr ? 'أضف ملعبك الأول للبدء' : 'Add your first stadium to start',
 textAlign: TextAlign.center,
 style: Theme.of(context).textTheme.bodyLarge?.copyWith(
 color: VSPColors.textSecondary, fontSize: VspTypeSize.title,
 ),
 ),
 const Spacer(),
 SizedBox(
 width: double.infinity, height: 56,
 child: ElevatedButton(
 onPressed: () => Navigator.push(
 context,
 MaterialPageRoute(builder: (_) => const AddStadiumWizard()),
 ),
 style: ElevatedButton.styleFrom(
 backgroundColor: VSPColors.accent,
 foregroundColor: Colors.black,
 shape: RoundedRectangleBorder(
 borderRadius: BorderRadius.circular(VSPRadius.xl),
 ),
 ),
 child: Text(
 isAr ? 'إضافة ملعب' : 'Add stadium',
 style: const TextStyle(fontWeight: FontWeight.bold, fontSize: VspTypeSize.title),
 ),
 ),
 ),
              const SizedBox(height: VSPSpacing.md),
              TextButton(
                onPressed: () async {
                  final uid = authProvider.currentUser?.uid ?? authProvider.userModel?.uid;
                  if (uid != null) {
                    await UserRepository().updateOnboardingConfirmed(uid, true);
                  }
                  await authProvider.updateProfile({
                    'is_onboarding_confirmed': true,
                  });
                  if (context.mounted) {
                    context.go('/owner');
                  }
                },
                child: Text(
                  isAr ? 'هضيف الملعب بعدين' : "I'll add stadium later",
                  style: const TextStyle(
                    color: VSPColors.textSecondary,
                    fontSize: VspTypeSize.body,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
 const SizedBox(height: VSPSpacing.lg),
 ],
 ),
 );
 }

        final double onboardingProgress = stadiums.isNotEmpty
            ? _calculateOnboardingProgress(stadiums.first)
            : 0.0;
        final int progressPct = (onboardingProgress * 100).toInt();

 return SingleChildScrollView(
 physics: const BouncingScrollPhysics(),
 padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
 child: Column(
 crossAxisAlignment: CrossAxisAlignment.center,
 children: [
 const SizedBox(height: VSPSpacing.lg),
 Text(
 isAr ? 'ملاعبك المضافة' : 'Your Stadiums',
 style: Theme.of(context).textTheme.displaySmall?.copyWith(
 color: VSPColors.textPrimary, fontWeight: FontWeight.w900,
 ),
 ),
 const SizedBox(height: VSPSpacing.lg),

 // Goal Gradient Progress Card
 Container(
 width: double.infinity,
 padding: const EdgeInsets.all(VspSpace.inset),
 margin: const EdgeInsets.only(bottom: 14),
 decoration: BoxDecoration(
 color: VSPColors.surface,
 borderRadius: BorderRadius.circular(VSPRadius.lg),
 border: Border.all(color: VSPColors.accent.withValues(alpha: 0.3)),
 ),
 child: Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Row(
 mainAxisAlignment: MainAxisAlignment.spaceBetween,
 children: [
 Row(
 children: [
 const Icon(Iconsax.chart_1_copy, color: VSPColors.accent, size: 18),
 const SizedBox(width: VSPSpacing.sm),
 Text(
 isAr ? 'تقدم إكتمال ملفك الرياضي' : 'Profile Completion',
 style: const TextStyle(
 color: Colors.white,
 fontSize: VspTypeSize.bodySmall,
 fontWeight: FontWeight.bold,
 ),
 ),
 ],
 ),
 Container(
 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
 decoration: BoxDecoration(
 color: VSPColors.accent.withValues(alpha: 0.2),
 borderRadius: BorderRadius.circular(VspCorner.compact),
 ),
 child: Text(
 '$progressPct% ',
 style: const TextStyle(
 color: VSPColors.accent,
 fontSize: VspTypeSize.label,
 fontWeight: FontWeight.w900,
 ),
 ),
 ),
 ],
 ),
 const SizedBox(height: VspSpace.compact),
 ClipRRect(
 borderRadius: BorderRadius.circular(4),
 child: LinearProgressIndicator(
 value: onboardingProgress,
 minHeight: 6,
 backgroundColor: VSPColors.surfaceAlt,
 valueColor: const AlwaysStoppedAnimation<Color>(VSPColors.accent),
 ),
 ),
 const SizedBox(height: VSPSpacing.sm),
 Text(
 isAr
 ? 'أحسنت! قطعنا $progressPct% من الإعداد. تابع رفع الوثائق لتصل لـ 100% وتفعل شارة المالك الموثوق '
 : '$progressPct% complete! Finish uploading documents to reach 100% and earn your Verified Badge ',
 style: const TextStyle(
 color: VSPColors.textSecondary,
 fontSize: VspTypeSize.caption,
 height: 1.4,
 ),
 ),
 ],
 ),
 ),

 // ملاحظة المعاينة
 Container(
 width: double.infinity,
 padding: const EdgeInsets.all(VSPSpacing.md),
 decoration: BoxDecoration(
 color: VSPColors.accent.withValues(alpha: 0.1),
 borderRadius: BorderRadius.circular(VSPRadius.md),
 border: Border.all(color: VSPColors.accent.withValues(alpha: 0.3)),
 ),
 child: Row(
 children: [
 const Icon(Iconsax.flash_1_copy, color: VSPColors.accent, size: 20),
 const SizedBox(width: VSPSpacing.sm),
 Expanded(
 child: Text(
 isAr
 ? 'هكذا ستظهر ملاعبك وتفاصيلها أمام اللاعبين في التطبيق.'
 : 'This is how your stadiums will appear to players.',
 style: const TextStyle(
 color: VSPColors.accent, fontSize: VspTypeSize.bodySmall, fontWeight: FontWeight.bold,
 ),
 ),
 ),
 ],
 ),
 ),
 const SizedBox(height: VSPSpacing.lg),

 ListView.separated(
 shrinkWrap: true,
 physics: const NeverScrollableScrollPhysics(),
 itemCount: stadiums.length,
 separatorBuilder: (_, __) => const SizedBox(height: VSPSpacing.lg),
 itemBuilder: (context, index) {
 return StadiumCard(
 stadium: stadiums[index],
 isOwnerView: false,
 onTap: () {
 Navigator.push(
 context,
 MaterialPageRoute(
 builder: (_) => AddStadiumWizard(stadiumId: stadiums[index].id),
 ),
 );
 },
 );
 },
 ),
 const SizedBox(height: VSPSpacing.xxxl),

 Column(
 children: [
 SizedBox(
 width: double.infinity, height: 56,
 child: ElevatedButton.icon(
 // Gate: Check subscription before allowing second stadium
 onPressed: () => _onAddAnotherStadium(context, stadiums, isAr),
 icon: const Icon(Iconsax.add_circle_copy, color: Colors.white),
 label: Text(
 isAr ? 'إضافة ملعب آخر' : 'Add another stadium',
 style: const TextStyle(fontWeight: FontWeight.bold, fontSize: VspTypeSize.title),
 ),
 style: ElevatedButton.styleFrom(
 backgroundColor: VSPColors.surfaceAlt,
 foregroundColor: Colors.white,
 side: const BorderSide(color: VSPColors.divider),
 shape: RoundedRectangleBorder(
 borderRadius: BorderRadius.circular(VSPRadius.xl),
 ),
 ),
 ),
 ),
 const SizedBox(height: VSPSpacing.md),
 SizedBox(
 width: double.infinity, height: 56,
 child: ElevatedButton(
 onPressed: () async {
 final uid = authProvider.currentUser?.uid;
 final updatedAdditional =
 FacilityOnboardingService.buildOnboardingConfirmedPayload(
 authProvider.userModel?.additionalData,
 );
 if (uid != null) {
 await UserRepository().updateOnboardingStatus(uid, updatedAdditional);
 }
 await authProvider.updateProfile({
 'additionalData': updatedAdditional,
 });
 if (!context.mounted) return;
 // FIX: Use GoRouter instead of Navigator.push to keep
 // redirect logic consistent and avoid broken GoRouter state
 context.go('/documentation');
 },
 style: ElevatedButton.styleFrom(
 backgroundColor: VSPColors.accent,
 foregroundColor: Colors.black,
 shape: RoundedRectangleBorder(
 borderRadius: BorderRadius.circular(VSPRadius.xl),
 ),
 ),
 child: Text(
 isAr ? 'متابعة لرفع الوثائق' : 'Continue to Upload Docs',
 style: const TextStyle(fontWeight: FontWeight.bold, fontSize: VspTypeSize.title),
 ),
 ),
 ),
 ],
 ),
 const SizedBox(height: VSPSpacing.xxl),
 ],
 ),
 );
 }),
 ),
 );
 }
}
