import 'package:vsp_application/core/ui/tokens/vsp_type_size.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';

/// Reusable athletic gradient progress bar backed by VSP Design System V3.2.
/// Avoids indiscriminate neon green by mapping progress to tier metallics or semantic blue on completion.
class VspXpProgressBar extends StatelessWidget {
  final double progress;
  final Color fillColor;
  final Color? trailingFillColor;
  final bool isCompleted;
  final double height;

  const VspXpProgressBar({
    super.key,
    required this.progress,
    required this.fillColor,
    this.trailingFillColor,
    this.isCompleted = false,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Gradient gradient = isCompleted
        ? VSPDSGamification.completedBlueFill
        : LinearGradient(
            colors: [
              fillColor.withValues(alpha: 0.82),
              trailingFillColor ?? fillColor,
            ],
          );

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: VSPDSGamification.xpTrackBg,
        borderRadius: BorderRadius.circular(VspCorner.track),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final targetWidth = constraints.maxWidth * clamped;
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: AnimatedContainer(
              duration: disableAnim
                  ? Duration.zero
                  : const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              width: targetWidth,
              height: height,
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(VspCorner.track),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Arena Prestige segmented XP progress bar for Monthly Missions.
class VspSegmentedXpBar extends StatelessWidget {
  final int totalSteps;
  final int completedSteps;
  final Color activeColor;
  final double height;

  const VspSegmentedXpBar({
    super.key,
    required this.totalSteps,
    required this.completedSteps,
    required this.activeColor,
    this.height = 5,
  });

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalSteps.clamp(1, 12);
    final safeDone = completedSteps.clamp(0, safeTotal);

    return Row(
      children: List.generate(safeTotal, (index) {
        final isOn = index < safeDone;
        return Expanded(
          child: Container(
            height: height,
            margin: EdgeInsetsDirectional.only(
              end: index == safeTotal - 1 ? 0 : 3,
            ),
            decoration: BoxDecoration(
              color: isOn ? activeColor : VSPDSColors.white10,
              borderRadius: BorderRadius.circular(VspCorner.track),
            ),
          ),
        );
      }),
    );
  }
}
