import 'package:flutter/material.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';

/// Full-screen onboarding slide presenting hero visual, copy, and auth actions.
class WelcomeOnboardingSlide extends StatelessWidget {
  final int index;
  final double screenHeight;

  const WelcomeOnboardingSlide({
    super.key,
    required this.index,
    required this.screenHeight,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final String title;
    final String subtitle;
    final String imagePath;

    if (index == 0) {
      title = l10n.welcomePage1Title;
      subtitle = l10n.welcomePage1Subtitle;
      imagePath = "assets/images/welcome_onboarding_3.jpg";
    } else if (index == 1) {
      title = l10n.welcomePage2Title;
      subtitle = l10n.welcomePage2Subtitle;
      imagePath = "assets/images/welcome_onboarding_2.jpg";
    } else {
      title = l10n.welcomePage3Title;
      subtitle = l10n.welcomePage3Subtitle;
      imagePath = "assets/images/welcome_onboarding_1.jpg";
    }

    final compact = screenHeight < 700;
    final imageFraction = index == 2 ? (compact ? 0.37 : 0.46) : 0.52;
    final imageHeight = (screenHeight * imageFraction).clamp(0.0, 480.0);
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom + (index == 2 ? 16.0 : 86.0);

    return Column(
      children: [
        // 1. Hero Stadium Header Image with Gradient Blend
        SizedBox(
          height: imageHeight,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(imagePath, fit: BoxFit.cover),
              // Premium Dark Gradient Mask
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      VSPColors.black80,
                      Colors.transparent,
                      VSPColors.background.withValues(alpha: 0.5),
                      VSPColors.background,
                    ],
                    stops: const [0.0, 0.3, 0.75, 1.0],
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Centered Onboarding Content
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => ColoredBox(
              color: VSPColors.background,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24, 8, 24, bottomPadding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - bottomPadding - 8)
                        .clamp(0.0, double.infinity),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (index == 2) ...[
                        // VSP Logo
                        Hero(
                          tag: 'app_logo',
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: compact ? 48 : 64,
                            height: compact ? 48 : 64,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: VSPSpacing.lg),
                      ],

                      // Title
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: VSPColors.textPrimary,
                          height: 1.2,
                          letterSpacing: -0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: VSPSpacing.md),

                      // Subtitle
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: VspTypeSize.subtitle,
                            color: VSPColors.textSecondary,
                            height: 1.5,
                            fontWeight: FontWeight.w400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
