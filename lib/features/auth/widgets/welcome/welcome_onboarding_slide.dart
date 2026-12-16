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
    final imageHeight = (screenHeight * imageFraction).clamp(160.0, 480.0);
    const topPadding = 8.0;
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom + (index == 2 ? 16.0 : 86.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        // At rest the image and fade keep their original window-based
        // bounds. When there is less room, scroll the slide instead of
        // cutting the artwork or letting copy sit under the action bar.
        final copyMinHeight =
            (constraints.maxHeight - imageHeight - topPadding - bottomPadding)
                .clamp(0.0, double.infinity);
        return SingleChildScrollView(
          key: PageStorageKey('welcome-slide-$index'),
          child: Column(
            children: [
              SizedBox(
                height: imageHeight,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(imagePath, fit: BoxFit.cover),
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
              Padding(
                padding: EdgeInsets.fromLTRB(24, topPadding, 24, bottomPadding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: copyMinHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (index == 2) ...[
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
            ],
          ),
        );
      },
    );
  }
}
