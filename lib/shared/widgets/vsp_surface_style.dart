import 'package:flutter/material.dart';

import '../../core/ui/tokens/vsp_design_tokens.dart';

/// Shared surface treatment for cards and selectable controls. Selection uses
/// the brand color without any shadow or background glow.
abstract final class VspSurfaceStyle {
  static BoxDecoration card({bool selected = false}) => BoxDecoration(
        color: selected
            ? VSPDSSemanticColors.surfaceRaised
            : VSPDSSemanticColors.surface,
        borderRadius: BorderRadius.circular(VSPDSRadius.md),
        border: Border.all(
          color: selected
              ? VSPDSSemanticColors.accent
              : VSPDSSemanticColors.border,
          width: selected ? VSPDSBorders.focus : VSPDSBorders.standard,
        ),
      );
}
