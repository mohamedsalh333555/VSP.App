import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';

/// Compact progress indicator; the primary CTA owns the brand accent.
class AddStadiumStepIndicator extends StatelessWidget {
  final int currentStep;
  final bool isEditing;

  const AddStadiumStepIndicator({
    super.key,
    required this.currentStep,
    required this.isEditing,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final labels = isArabic
        ? const ['البيانات', 'الخدمات', 'الصور']
        : const ['Details', 'Features', 'Photos'];
    final step = currentStep.clamp(0, 2).toInt();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: VSPSpacing.grid2,
        vertical: VSPSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic
                ? '${labels[step]} · الخطوة ${step + 1} من 3'
                : '${labels[step]} · Step ${step + 1} of 3',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: VSPSpacing.sm),
          Row(
            children: List.generate(labels.length, (index) => Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: index == labels.length - 1 ? 0 : VSPSpacing.xs,
                ),
                child: Semantics(
                  label: labels[index],
                  selected: index == step,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: index <= step
                          ? VSPColors.textPrimary
                          : VSPColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(VSPRadius.xs),
                    ),
                  ),
                ),
              ),
            )),
          ),
        ],
      ),
    );
  }
}
