import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';

void main() {
  test('English and digits use Poppins with Tajawal for Arabic glyphs', () {
    final styles = <TextStyle?>[
      AppTheme.darkTheme.textTheme.bodyMedium,
      VSPDSTypography.navigationSelected,
      VSPDSTypography.navigationUnselected,
      VSPDSTypography.numeric,
      VSPDSTypography.compactButton,
      VSPDSTypography.priceHero,
    ];
    for (final style in styles) {
      expect(style?.fontFamily, 'Poppins');
      expect(style?.fontFamilyFallback?.first, 'Tajawal');
    }
  });
}
