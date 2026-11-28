import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../data/models/team_gamification_models.dart';

/// Displays the team's annual 3D metallic shield crest.
/// Uses the sculpted PNG asset when bundled under assets/images/shields/
/// and frames unranked / hero presentations on a dark brushed metallic plate.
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
    this.showGlow = true,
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
    final assetPath = widget.tier.assetPath;
    final color = widget.tier.primaryColor;
    final isHero = widget.size >= 48;
    final isUnranked = widget.tier == TeamShieldTier.none;

    Widget emblem = assetPath != null
        ? Image.asset(
            assetPath,
            width: isHero ? widget.size * 0.88 : widget.size,
            height: isHero ? widget.size * 0.88 : widget.size,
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
      child: isHero
          ? Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    color.withValues(alpha: isUnranked ? 0.08 : 0.22),
                    VSPDSGamification.arenaDark,
                  ],
                  stops: const [0.1, 0.95],
                ),
                border: Border.all(
                  color: color.withValues(alpha: isUnranked ? 0.25 : 0.45),
                  width: 1.2,
                ),
                boxShadow: (widget.showGlow && !isUnranked)
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.18),
                          blurRadius: 16,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
              child: Center(child: emblem),
            )
          : Center(child: emblem),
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
      _ => Iconsax.shield_tick_copy,
    };
    return Container(
      width: size * 0.72,
      height: size * 0.72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: VSPDSGamification.arenaElevated,
        border: Border.all(
          color: tier.primaryColor.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        iconData,
        size: size * 0.38,
        color: tier.primaryColor.withValues(
          alpha: tier == TeamShieldTier.none ? 0.65 : 1.0,
        ),
      ),
    );
  }
}
