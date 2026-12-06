import 'package:flutter/material.dart';
import '../../core/ui/tokens/vsp_tokens.dart';

/// A horizontal home preview with natural card height and a visible next card
/// on common phone widths. Reading direction follows the app locale.
class VspHorizontalCardRail extends StatelessWidget {
  final List<Widget> children;

  const VspHorizontalCardRail({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      final viewport = constraints.maxWidth;
      final available = viewport - 2 * VSPSpacing.page;
      final width = children.length == 1
          ? available.clamp(0.0, 440.0).toDouble()
          : (available - 20).clamp(0.0, 440.0).toDouble();
      // Keep the cards readable on narrow devices rather than squeezing
      // the three-column booking details just to show a preview sliver.
      final cardWidth = width < 288 && available >= 288 ? 288.0 : width;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.page),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: VSPSpacing.sm),
              SizedBox(width: cardWidth, child: children[i]),
            ],
          ],
        ),
      );
    });
  }
}
