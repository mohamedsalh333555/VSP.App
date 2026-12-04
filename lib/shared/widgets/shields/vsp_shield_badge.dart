import 'package:flutter/material.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../data/models/team_gamification_models.dart';

/// Display state only. The server remains authoritative for the earned tier.
enum VspShieldState { current, earned, locked, next, historical, newUnlock }

VspShieldState shieldStateForTier(TeamShieldTier tier, TeamShieldTier current) {
  if (tier == current) return VspShieldState.current;
  if (tier.index < current.index) return VspShieldState.earned;
  if (tier == current.nextTier) return VspShieldState.next;
  return VspShieldState.locked;
}

/// Single rendering contract for every shield. Original artwork is preserved;
/// only uniform scale, transparent padding, and status markers may differ.
class VspShieldBadge extends StatefulWidget {
  final TeamShieldTier tier;
  final double size;
  final bool animateReveal;
  final bool showLabel;

  /// Kept for compatibility with existing callers. No extra halo is rendered.
  final bool showGlow;
  final bool? isArabic;
  final VspShieldState displayState;
  final bool showStateMarker;

  const VspShieldBadge({
    super.key,
    required this.tier,
    this.size = 56,
    this.animateReveal = false,
    this.showLabel = false,
    this.showGlow = false,
    this.isArabic,
    this.displayState = VspShieldState.current,
    this.showStateMarker = false,
  });

  /// Exact nontransparent bounds measured on the bundled 512×512 PNGs.
  /// The asset contract test detects changed artwork/padding.
  static Rect artworkBounds(TeamShieldTier tier) => switch (tier) {
    TeamShieldTier.none => const Rect.fromLTRB(70, 31, 441, 481),
    TeamShieldTier.gold => const Rect.fromLTRB(60, 32, 452, 480),
    TeamShieldTier.platinum => const Rect.fromLTRB(59, 32, 452, 480),
    TeamShieldTier.diamond => const Rect.fromLTRB(63, 32, 449, 480),
    TeamShieldTier.elite => const Rect.fromLTRB(64, 32, 448, 480),
    TeamShieldTier.legendary => const Rect.fromLTRB(62, 32, 450, 480),
    TeamShieldTier.immortal => const Rect.fromLTRB(56, 32, 455, 480),
  };

  @override
  State<VspShieldBadge> createState() => _VspShieldBadgeState();
}

class _VspShieldBadgeState extends State<VspShieldBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: VSPDSMotion.shieldReveal,
      value: widget.animateReveal ? 0 : 1,
    );
    _scale = _ctrl.drive(
      Tween<double>(
        begin: 0.85,
        end: 1,
      ).chain(CurveTween(curve: VSPDSMotion.standardCurve)),
    );
    if (widget.animateReveal) _ctrl.forward();
  }

  @override
  void didUpdateWidget(covariant VspShieldBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animateReveal &&
        (!oldWidget.animateReveal ||
            oldWidget.tier != widget.tier ||
            oldWidget.displayState != widget.displayState)) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _statusLabel(bool ar) {
    if (widget.tier == TeamShieldTier.none) return '';
    return switch (widget.displayState) {
      VspShieldState.current => ar ? 'الدرع الحالي' : 'Current shield',
      VspShieldState.earned => ar ? 'مكتسب' : 'Earned',
      VspShieldState.locked => ar ? 'مقفل' : 'Locked',
      VspShieldState.next => ar ? 'الدرع التالي' : 'Next shield',
      VspShieldState.historical => ar ? 'موسم سابق' : 'Past season',
      VspShieldState.newUnlock => ar ? 'ترقية جديدة' : 'New unlock',
    };
  }

  @override
  Widget build(BuildContext context) {
    final tier = widget.tier;
    final size = widget.size;
    final isUnranked = tier == TeamShieldTier.none;
    final locked =
        !isUnranked &&
        (widget.displayState == VspShieldState.locked ||
            widget.displayState == VspShieldState.next);
    final asset = tier.assetPath ?? VSPDSGamificationAssets.badgeLocked;
    final bounds = VspShieldBadge.artworkBounds(tier);
    // Normalize the longest visible dimension to 90% of the requested size.
    // Fit the full original PNG; clipping affects only transparent pixels.
    final scale =
        size *
        0.90 /
        (bounds.width > bounds.height ? bounds.width : bounds.height);
    final imageSize = 512 * scale;
    final image = Image.asset(
      asset,
      width: imageSize,
      height: imageSize,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true,
      errorBuilder: (_, __, ___) => Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: VSPDSSemanticColors.textSecondary,
          size: size * 0.40,
        ),
      ),
    );
    final markerSize = (size * 0.32).clamp(11.0, 24.0).toDouble();
    Widget crest = SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: size / 2 - bounds.center.dx * scale,
            top: size / 2 - bounds.center.dy * scale,
            width: imageSize,
            height: imageSize,
            child: Opacity(
              opacity: locked
                  ? (widget.displayState == VspShieldState.next ? 0.60 : 0.34)
                  : 1,
              child: image,
            ),
          ),
          if (locked ||
              (widget.showStateMarker &&
                  !isUnranked &&
                  (widget.displayState == VspShieldState.current ||
                      widget.displayState == VspShieldState.earned)))
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: markerSize,
                height: markerSize,
                decoration: BoxDecoration(
                  color: VSPDSSemanticColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(VSPDSRadius.sm),
                ),
                child: Icon(
                  locked
                      ? Icons.lock_outline
                      : widget.displayState == VspShieldState.current
                      ? Icons.radio_button_checked
                      : Icons.check,
                  color: VSPDSSemanticColors.textPrimary,
                  size: markerSize * 0.72,
                ),
              ),
            ),
        ],
      ),
    );
    if (widget.animateReveal &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
        !isUnranked &&
        !locked) {
      crest = ScaleTransition(scale: _scale, child: crest);
    }

    final isArabic =
        widget.isArabic ??
        Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final name = tier.label(isArabic);
    final status = _statusLabel(isArabic);
    return Semantics(
      label: status.isEmpty ? name : '$name · $status',
      excludeSemantics: true,
      selected: !isUnranked && widget.displayState == VspShieldState.current,
      child: !widget.showLabel
          ? crest
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                crest,
                const SizedBox(height: VSPDSSpacing.xs),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: locked
                        ? VSPDSSemanticColors.textSecondary
                        : VSPDSSemanticColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: VSPDSTypeScale.label,
                  ),
                ),
              ],
            ),
    );
  }
}
