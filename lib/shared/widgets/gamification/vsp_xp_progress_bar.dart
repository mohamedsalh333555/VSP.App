import 'package:flutter/material.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';

/// Reusable athletic gradient progress bar backed by VSP Design System V2.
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
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Gradient gradient = isCompleted
        ? VSPDSGamification.completedBlueFill
        : LinearGradient(
            colors: [
              fillColor.withValues(alpha: 0.78),
              trailingFillColor ?? fillColor,
            ],
          );

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: VSPDSGamification.xpTrackBg,
        borderRadius: BorderRadius.circular(VSPDSRadius.full),
        border: Border.all(color: VSPDSColors.white08, width: 0.6),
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
                borderRadius: BorderRadius.circular(VSPDSRadius.full),
              ),
            ),
          );
        },
      ),
    );
  }
}
