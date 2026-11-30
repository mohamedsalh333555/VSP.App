import 'package:flutter/material.dart';
import '../../../../../core/ui/tokens/vsp_tokens.dart';

class InsightsRadialHeroCard extends StatelessWidget {
  final double currentRevenue;
  final double previousRevenue;
  final String periodLabel;
  final String comparisonLabel;
  final bool isArabic;

  const InsightsRadialHeroCard({
    super.key,
    required this.currentRevenue,
    required this.previousRevenue,
    required this.periodLabel,
    required this.comparisonLabel,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final currency = isArabic ? 'ج.م' : 'EGP';
    String amount(double value) => value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VSPSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isArabic ? 'إيراد $periodLabel' : 'Revenue · $periodLabel'),
          Text('${amount(currentRevenue)} $currency', style: Theme.of(context).textTheme.headlineMedium),
          Text('$comparisonLabel · ${amount(previousRevenue)} $currency'),
        ],
      ),
    );
  }
}
