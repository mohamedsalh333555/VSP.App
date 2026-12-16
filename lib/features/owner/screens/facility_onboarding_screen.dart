import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/repositories/stadium_repository.dart';
import '../../../core/repositories/user_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../data/models.dart';
import 'add_stadium_wizard.dart';
import '../services/facility_onboarding_service.dart';
import '../../../shared/widgets/stadium_card.dart';

class FacilityOnboardingScreen extends StatefulWidget {
  const FacilityOnboardingScreen({super.key});

  @override
  State<FacilityOnboardingScreen> createState() =>
      _FacilityOnboardingScreenState();
}

class _FacilityOnboardingScreenState extends State<FacilityOnboardingScreen> {
  Stream<List<Stadium>>? _stadiumsStream;
  String? _cachedUid;
  int _readRevision = 0;

  Stream<List<Stadium>> _getStadiumsStream(String uid) {
    if (_stadiumsStream != null && _cachedUid == uid) {
      return _stadiumsStream!;
    }
    _cachedUid = uid;
    final repository =
        context.read<StadiumRepository?>() ?? StadiumRepository();
    _stadiumsStream = repository.watchOwnerStadiumsForSetup(uid);
    return _stadiumsStream!;
  }

  void _retryRead() {
    setState(() {
      _stadiumsStream = null;
      _readRevision++;
    });
  }

  Widget _readUnavailable(bool isAr, {required bool canRetry}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(VSPSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            canRetry
                ? (isAr ? 'تعذّر تحميل ملاعبك' : 'Could not load your stadiums')
                : (isAr
                      ? 'سجّل الدخول لعرض ملاعبك'
                      : 'Sign in to view your stadiums'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (canRetry)
            TextButton(
              onPressed: _retryRead,
              child: Text(isAr ? 'حاول تاني' : 'Try again'),
            ),
        ],
      ),
    ),
  );

  void _openStadiumWizard({String? stadiumId}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddStadiumWizard(stadiumId: stadiumId)),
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
    ];
    final completed = steps.where((s) => s).length;
    return steps.isEmpty ? 0.0 : (completed / steps.length).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final uid = authProvider.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      _cachedUid = null;
      _stadiumsStream = null;
    }
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      body: SafeArea(
        child: uid.isEmpty
            ? _readUnavailable(isAr, canRetry: false)
            : StreamBuilder<List<Stadium>>(
                key: ValueKey((uid, _readRevision)),
                stream: _getStadiumsStream(uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: VSPColors.accent),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return _readUnavailable(isAr, canRetry: true);
                  }
                  final stadiums = snapshot.requireData;
                  final hasStadiums = stadiums.isNotEmpty;

                  if (!hasStadiums) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 16.0,
                      ),
                      child: Column(
                        children: [
                          const Spacer(),
                          Text(
                            isAr ? 'أضف ملعبك الأول' : 'Add your first stadium',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(
                                  color: VSPColors.textPrimary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: VspTypeSize.pageTitle,
                                ),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: () => _openStadiumWizard(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: VSPColors.accent,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    VSPRadius.xl,
                                  ),
                                ),
                              ),
                              child: Text(
                                isAr ? 'إضافة ملعب' : 'Add stadium',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: VspTypeSize.title,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: VSPSpacing.md),
                          TextButton(
                            onPressed: () async {
                              final uid =
                                  authProvider.currentUser?.uid ??
                                  authProvider.userModel?.uid;
                              if (uid != null) {
                                await UserRepository()
                                    .updateOnboardingConfirmed(uid, true);
                              }
                              await authProvider.updateProfile({
                                'is_onboarding_confirmed': true,
                              });
                              if (context.mounted) {
                                context.go('/owner');
                              }
                            },
                            child: Text(
                              isAr
                                  ? 'هضيف الملعب بعدين'
                                  : "I'll add stadium later",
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 16.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: VSPSpacing.lg),
                        Text(
                          isAr ? 'ملاعبك المضافة' : 'Your Stadiums',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                color: VSPColors.textPrimary,
                                fontWeight: FontWeight.w900,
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
                            border: Border.all(color: VSPColors.divider),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Iconsax.chart_1_copy,
                                          color: VSPColors.accent,
                                          size: 18,
                                        ),
                                        const SizedBox(width: VSPSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            isAr
                                                ? 'اكتمال بيانات الملعب'
                                                : 'Stadium details complete',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: VspTypeSize.bodySmall,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: VSPSpacing.sm),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: VSPColors.accent.withValues(
                                        alpha: 0.2,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        VspCorner.compact,
                                      ),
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
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        VSPColors.accent,
                                      ),
                                ),
                              ),
                              const SizedBox(height: VSPSpacing.sm),
                              Text(
                                isAr
                                    ? 'النسبة خاصة ببيانات الملعب، مش اعتماد التوثيق أو الظهور للاعبين.'
                                    : 'This measures stadium details, not verification or player visibility.',
                                style: const TextStyle(
                                  color: VSPColors.textSecondary,
                                  fontSize: VspTypeSize.caption,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Text(
                          switch (authProvider.userModel?.verificationStatus) {
                            'approved' =>
                              isAr
                                  ? 'توثيق المالك: معتمد'
                                  : 'Owner verification: approved',
                            'pending' =>
                              isAr
                                  ? 'توثيق المالك: قيد المراجعة'
                                  : 'Owner verification: in review',
                            'rejected' =>
                              isAr
                                  ? 'توثيق المالك: محتاج تصحيح'
                                  : 'Owner verification: needs correction',
                            _ =>
                              isAr
                                  ? 'حالة توثيق المالك مش متاحة'
                                  : 'Owner verification status unavailable',
                          },
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: VSPSpacing.md),

                        // ملاحظة المعاينة
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(VSPSpacing.md),
                          decoration: BoxDecoration(
                            color: VSPColors.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(VSPRadius.md),
                            border: Border.all(color: VSPColors.divider),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Iconsax.flash_1_copy,
                                color: VSPColors.accent,
                                size: 20,
                              ),
                              const SizedBox(width: VSPSpacing.sm),
                              Expanded(
                                child: Text(
                                  isAr ? 'معاينة الملعب' : 'Stadium preview',
                                  style: const TextStyle(
                                    color: VSPColors.accent,
                                    fontSize: VspTypeSize.bodySmall,
                                    fontWeight: FontWeight.bold,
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
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: VSPSpacing.lg),
                          itemBuilder: (context, index) {
                            return StadiumCard(
                              stadium: stadiums[index],
                              isOwnerView: false,
                              onTap: () => _openStadiumWizard(
                                stadiumId: stadiums[index].id,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: VSPSpacing.xxxl),

                        Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton.icon(
                                onPressed: () => _openStadiumWizard(),
                                icon: const Icon(
                                  Iconsax.add_circle_copy,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  isAr
                                      ? 'إضافة ملعب آخر'
                                      : 'Add another stadium',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: VspTypeSize.title,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: VSPColors.surfaceAlt,
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: VSPColors.divider,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      VSPRadius.xl,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: VSPSpacing.md),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () async {
                                  final uid = authProvider.currentUser?.uid;
                                  final updatedAdditional =
                                      FacilityOnboardingService.buildOnboardingConfirmedPayload(
                                        authProvider.userModel?.additionalData,
                                      );
                                  if (uid != null) {
                                    await UserRepository()
                                        .updateOnboardingStatus(
                                          uid,
                                          updatedAdditional,
                                        );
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
                                    borderRadius: BorderRadius.circular(
                                      VSPRadius.xl,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  isAr
                                      ? 'متابعة لرفع الوثائق'
                                      : 'Continue to Upload Docs',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: VspTypeSize.title,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: VSPSpacing.xxl),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
