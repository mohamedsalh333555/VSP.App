import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/ui/vsp_ui.dart';
import '../../../core/config/app_env.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../widgets/welcome/scale_animated_button.dart';
import '../widgets/welcome/welcome_language_button.dart';
import '../widgets/welcome/welcome_onboarding_slide.dart';

/// Welcome Screen - State-of-the-Art Glassmorphic Onboarding Experience.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (AppEnv.isDemo) debugPrint('VSP_DEMO_WELCOME_RENDERED');
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final hasError =
          auth.errorMessage != null && auth.errorMessage!.isNotEmpty;

      if (hasError) {
        VSPFeedback.showError(context, auth.errorMessage!);
        auth.clearError(); // تفريغ الخطأ فور عرضه لمنع التكرار
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final isActive = _currentPage == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4.0),
          height: 6,
          width: isActive ? 28.0 : 8.0,
          decoration: BoxDecoration(
            color: isActive
                ? VSPColors.accent
                : VSPColors.textSecondary.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }

  Widget _buildNextFAB() {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Semantics(
      button: true,
      label: isAr ? 'التالي' : 'Next',
      child: ScaleAnimatedButton(
        onPressed: () {
          if (_currentPage < 2) {
            _pageController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        },
        child: Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            color: VSPColors.accent,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: VSPColors.black80,
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            isAr ? Iconsax.arrow_left_2_copy : Iconsax.arrow_right_3_copy,
            color: Colors.black,
            size: 20,
          ),
        ),
      ),
    );
  }

  void _startAs(String type) {
    context.read<AuthProvider>().setUserType(type);
    context.push(
      type == 'owner' ? '/create-account-owner' : '/create-account-player',
    );
  }

  Widget _buildAuthActions(AppLocalizations l10n) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return ColoredBox(
      color: VSPColors.background,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('welcome-owner'),
                      onPressed: () => _startAs('owner'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: VSPColors.textPrimary,
                        backgroundColor: VSPColors.surface,
                      ),
                      child: Text(
                        ar ? 'أنا صاحب ملعب' : 'I own a venue',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: VSPSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('welcome-player'),
                      onPressed: () => _startAs('player'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: VSPColors.accent,
                        foregroundColor: VSPColors.background,
                      ),
                      child: Text(
                        ar ? 'ابدأ كلاعب' : 'Start as a player',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton(
                key: const ValueKey('welcome-login'),
                onPressed: () => context.push('/login'),
                style: TextButton.styleFrom(foregroundColor: VSPColors.accent),
                child: Text(l10n.login, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: VSPColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: VSPScaffold(
        backgroundColor: VSPColors.background,
        body: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    // 1. PageView for sliding onboarding content
                    PageView(
                      controller: _pageController,
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                        });
                      },
                      children: [
                        WelcomeOnboardingSlide(
                          index: 0,
                          screenHeight: constraints.maxHeight,
                        ),
                        WelcomeOnboardingSlide(
                          index: 1,
                          screenHeight: constraints.maxHeight,
                        ),
                        WelcomeOnboardingSlide(
                          index: 2,
                          screenHeight: constraints.maxHeight,
                        ),
                      ],
                    ),

                    // 2. Fixed Top Safe Bar
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: 24.0,
                            right: 24.0,
                            top: 12.0,
                            bottom: 4.0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Glass Back Arrow (Only visible when page > 0)
                              _currentPage > 0
                                  ? VSPBackButton(
                                      onTap: () {
                                        _pageController.previousPage(
                                          duration: const Duration(
                                            milliseconds: 300,
                                          ),
                                          curve: Curves.easeInOut,
                                        );
                                      },
                                    )
                                  : const SizedBox(width: 38, height: 38),

                              // Language switch button + Skip button
                              Row(
                                children: [
                                  const WelcomeLanguageButton(),
                                  if (_currentPage < 2) ...[
                                    const SizedBox(width: VSPSpacing.sm),
                                    TextButton(
                                      onPressed: () =>
                                          _pageController.animateToPage(
                                            2,
                                            duration: const Duration(
                                              milliseconds: 350,
                                            ),
                                            curve: Curves.easeInOut,
                                          ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: VSPColors.textSecondary
                                            .withValues(alpha: 0.7),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        minimumSize: const Size(48, 48),
                                      ),
                                      child: Text(
                                        l10n.skipButton,
                                        style: const TextStyle(
                                          fontSize: VspTypeSize.bodySmall,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 3. Fixed Bottom indicators & FAB (Only on Pages 0 & 1)
                    if (_currentPage < 2)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24.0,
                              vertical: 16.0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildPageIndicator(),
                                _buildNextFAB(),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _buildAuthActions(l10n),
          ],
        ),
      ),
    );
  }
}
