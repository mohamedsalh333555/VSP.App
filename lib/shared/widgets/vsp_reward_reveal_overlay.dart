import 'package:vsp_application/core/ui/tokens/vsp_type_size.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/ui/tokens/vsp_design_tokens.dart';
import '../../data/models/team_gamification_models.dart';
import 'primary_button.dart';
import 'shields/vsp_shield_badge.dart';

/// Skippable celebratory reveal overlay for shield promotions, achievements, and championship milestones.
/// Strictly respects system Reduce Motion settings and keeps battery/GPU impact minimal.
class VspRewardRevealOverlay extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? badgeLabel;
  final TeamShieldTier? shieldTier;
  final String? assetPath;
  final IconData? icon;
  final Color accentColor;
  final bool isArabic;
  final VoidCallback onDismiss;

  const VspRewardRevealOverlay({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isArabic,
    required this.onDismiss,
    this.badgeLabel,
    this.shieldTier,
    this.assetPath,
    this.icon,
    this.accentColor = VSPDSGamification.podiumGold,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isArabic,
    String? badgeLabel,
    TeamShieldTier? shieldTier,
    String? assetPath,
    IconData? icon,
    Color accentColor = VSPDSGamification.podiumGold,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.82),
      builder: (ctx) => VspRewardRevealOverlay(
        title: title,
        subtitle: subtitle,
        isArabic: isArabic,
        badgeLabel: badgeLabel,
        shieldTier: shieldTier,
        assetPath: assetPath,
        icon: icon,
        accentColor: accentColor,
        onDismiss: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  @override
  State<VspRewardRevealOverlay> createState() => _VspRewardRevealOverlayState();
}

class _VspRewardRevealOverlayState extends State<VspRewardRevealOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final assetTier = TeamShieldTier.values.where(
      (tier) => tier.assetPath != null && tier.assetPath == widget.assetPath,
    ).firstOrNull;
    final displayTier = widget.shieldTier ?? assetTier;
    final card = Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(VspSpace.xxl),
        decoration: BoxDecoration(
          color: VSPDSGamification.arenaSurface,
          borderRadius: BorderRadius.circular(VSPDSRadius.dialog),
          border: Border.all(
            color: VSPDSSemanticColors.border,
            width: 1,
          ),
          boxShadow: const [VSPDSElevation.strong],
        ),
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: IconButton(
                onPressed: widget.onDismiss,
                tooltip: widget.isArabic ? 'تخطي' : 'Skip',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(
                  Iconsax.close_circle_copy,
                  color: VSPDSSemanticColors.textSecondary,
                ),
              ),
            ),
            if (displayTier != null)
              VspShieldBadge(
                tier: displayTier,
                size: 120,
                animateReveal: !disableAnim,
                showGlow: true,
                isArabic: widget.isArabic,
              )
            else if (widget.assetPath != null)
              Container(
                width: 120,
                height: 120,
                alignment: Alignment.center,
                child: Image.asset(
                  widget.assetPath!,
                  width: 108,
                  height: 108,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              )
            else
              SizedBox(
                width: 84,
                height: 84,
                child: Icon(
                  widget.icon ?? Iconsax.cup_copy,
                  size: 40,
                  color: VSPDSSemanticColors.textSecondary,
                ),
              ),
            const SizedBox(height: VspSpace.roomy),
            if (widget.badgeLabel != null && widget.badgeLabel!.isNotEmpty) ...[
              Text(
                widget.badgeLabel!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: VSPDSSemanticColors.textSecondary,
                ),
              ),
              const SizedBox(height: VspSpace.md),
            ],
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: VSPDSColors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: VspSpace.sm),
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: VSPDSSemanticColors.textSecondary,
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              text: widget.isArabic ? 'متابعة' : 'Continue',
              onPressed: widget.onDismiss,
            ),
          ],
          ),
        ),
      ),
    );

    if (disableAnim) return card;

    return ScaleTransition(
      scale: CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
        child: card,
      ),
    );
  }
}
