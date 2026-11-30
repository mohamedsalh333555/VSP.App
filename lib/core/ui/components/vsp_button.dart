import 'package:flutter/material.dart';
import '../tokens/vsp_design_tokens.dart';

/// Canonical VSP primary action.
///
/// API is intentionally backward-compatible so feature screens can migrate
/// without changing business behavior or navigation.
class VSPPrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? color;
  final Color? textColor;
  final double? height;
  final double? width;
  final EdgeInsetsGeometry? padding;
  final IconData? icon;
  final List<Color>? gradientColors;

  const VSPPrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.color,
    this.textColor,
    this.height,
    this.width,
    this.padding,
    this.icon,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedHeight = height ?? VSPDSizes.buttonHeight;
    final resolvedColor = color ?? VSPDSSemanticColors.accent;
    final resolvedTextColor = textColor ?? VSPDSColors.black;
    final isDisabled = onPressed == null || isLoading;

    return SizedBox(
      height: resolvedHeight,
      width: width ?? double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(VSPDSRadius.button),
          gradient: gradientColors == null
              ? null
              : LinearGradient(
                  colors: gradientColors!,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          color: gradientColors == null
              ? (isDisabled
                  ? resolvedColor.withValues(alpha: VSPDSOpacity.disabled)
                  : resolvedColor)
              : null,
          boxShadow: isDisabled
              ? const <BoxShadow>[]
              : const <BoxShadow>[VSPDSComponentEffects.buttonShadow],
        ),
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: resolvedTextColor,
            disabledForegroundColor:
                resolvedTextColor.withValues(alpha: VSPDSOpacity.disabled),
            elevation: VSPDSElevation.none,
            shadowColor: Colors.transparent,
            minimumSize: Size.zero,
            padding: padding ?? EdgeInsets.zero,
            shape: const StadiumBorder(),
            overlayColor: VSPDSColors.white12,
          ),
          child: isLoading
              ? SizedBox(
                  width: VSPDSizes.buttonProgress,
                  height: VSPDSizes.buttonProgress,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: resolvedTextColor,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (icon != null) ...<Widget>[
                      Icon(icon, size: VSPDSizes.iconMd),
                      const SizedBox(width: VSPDSSpacing.xs),
                    ],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          style: VSPDSTypography.button.copyWith(color: resolvedTextColor),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
