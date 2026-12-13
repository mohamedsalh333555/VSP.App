import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';

class FilterPricePanel extends StatelessWidget {
  final RangeValues priceRange;
  final bool noDepositOnly;
  final double maxDbPrice;
  final bool isArabic;
  final String currency;
  final ValueChanged<RangeValues> onPriceChanged;
  final ValueChanged<bool> onNoDepositChanged;

  const FilterPricePanel({
    super.key,
    required this.priceRange,
    required this.noDepositOnly,
    required this.maxDbPrice,
    required this.isArabic,
    required this.currency,
    required this.onPriceChanged,
    required this.onNoDepositChanged,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveMax = maxDbPrice > 0 ? maxDbPrice : 2000.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isArabic ? 'السعر بالساعة' : 'Price / Hour',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.body),
            ),
            Text(
              '${priceRange.start.round()} - ${priceRange.end.round()} $currency',
              style: const TextStyle(color: VSPColors.accent, fontWeight: FontWeight.w900, fontSize: VspTypeSize.bodySmall),
            ),
          ],
        ),
        const SizedBox(height: VSPSpacing.xs),
        Text(
          isArabic
              ? 'الحد الأقصى يعتمد على أعلى سعر مسجل (${effectiveMax.round()} ج.م)'
              : 'Max based on registered stadiums (${effectiveMax.round()} EGP)',
          style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.caption),
        ),
        const SizedBox(height: VSPSpacing.sm),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: VSPColors.accent,
            inactiveTrackColor: Colors.white10,
            thumbColor: VSPColors.accent,
            overlayColor: VSPColors.accent.withValues(alpha: 0.2),
            rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: RangeSlider(
            values: RangeValues(
              priceRange.start.clamp(0, effectiveMax),
              priceRange.end.clamp(0, effectiveMax),
            ),
            min: 0,
            max: effectiveMax,
            divisions: (effectiveMax / 50).clamp(1, 100).toInt(),
            labels: RangeLabels(
              priceRange.start.round().toString(),
              priceRange.end.round().toString(),
            ),
            onChanged: onPriceChanged,
          ),
        ),
      ],
    );
  }
}
