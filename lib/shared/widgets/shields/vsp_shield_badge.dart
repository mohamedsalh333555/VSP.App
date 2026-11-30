import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../data/models/team_gamification_models.dart';

/// Displays the team's annual 3D metallic shield crest (Arena Prestige V3.2).
/// Uses the sculpted PNG asset when bundled under assets/images/shields/ or
/// assets/images/gamification/, with a clean radial halo and zero nested box borders.
class VspShieldBadge extends StatefulWidget {
  final TeamShieldTier tier;
  final double size;
  final bool animateReveal;
  final bool showLabel;
  final bool showGlow;
  final bool isArabic;

  const VspShieldBadge({
    super.key,
    required this.tier,
    this.size = 56,
    this.animateReveal = false,
    this.showLabel = false,
    this.showGlow = false,
    this.isArabic = true,
  });

  @override
  State<VspShieldBadge> createState() => _VspShieldBadgeState();
}

class _VspShieldBadgeState extends State<VspShieldBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.animateReveal) {
      _ctrl.forward();
    }
  }

  @override
  void didUpdateWidget(covariant VspShieldBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animateReveal && oldWidget.tier != widget.tier) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isUnranked = widget.tier == TeamShieldTier.none;
    final assetPath = isUnranked
        ? VSPDSGamificationAssets.badgeLocked
        : widget.tier.assetPath;
    final color = widget.tier.primaryColor;
    final isHero = widget.size >= 48;

    Widget emblem = assetPath != null
        ? Image.asset(
            assetPath,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => _UnrankedOrFallbackCrest(
              tier: widget.tier,
              size: widget.size,
            ),
          )
        : _UnrankedOrFallbackCrest(
            tier: widget.tier,
            size: widget.size,
          );

    Widget crest = SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isHero && widget.animateReveal && widget.showGlow)
            Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    color.withValues(alpha: isUnranked ? 0.16 : 0.34),
                    color.withValues(alpha: isUnranked ? 0.04 : 0.08),
                    Colors.transparent,
                  ],
                  stops: const [0.1, 0.56, 0.88],
                ),
              ),
            ),
          emblem,
        ],
      ),
    );

    if (widget.animateReveal && !disableAnim && !isUnranked) {
      crest = ScaleTransition(
        scale: CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
        child: crest,
      );
    }

    if (!widget.showLabel) return crest;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        crest,
        const SizedBox(height: 6),
        Text(
          widget.tier.label(widget.isArabic),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _UnrankedOrFallbackCrest extends StatelessWidget {
  final TeamShieldTier tier;
  final double size;

  const _UnrankedOrFallbackCrest({required this.tier, required this.size});

  @override
  Widget build(BuildContext context) {
    final iconData = switch (tier) {
      TeamShieldTier.none => Icons.shield_outlined,
      TeamShieldTier.immortal => Iconsax.crown_1_copy,
      TeamShieldTier.legendary => Iconsax.award_copy,
      TeamShieldTier.gold => Icons.expand_less,
      TeamShieldTier.platinum => Icons.keyboard_double_arrow_up,
      TeamShieldTier.diamond => Icons.diamond_outlined,
      TeamShieldTier.elite => Icons.bolt,
    };
    return Container(
      width: size * 0.84,
      height: size * 0.84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: VSPDSGamification.arenaElevated,
        border: Border.all(
          color: tier.primaryColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        iconData,
        color: tier.primaryColor.withValues(alpha: 0.85),
        size: size * 0.42,
      ),
    );
  }
}
