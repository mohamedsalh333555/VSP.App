import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';

/// لوحة ملخص الدفع الإلكتروني الكامل 100% لتأكيد الحجز
class BookingFinancialSummary extends StatelessWidget {
  final Stadium stadium;
  final double totalPrice;
  final String? bookingTypeLabel;

  const BookingFinancialSummary({
    super.key,
    required this.stadium,
    required this.totalPrice,
    this.bookingTypeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.md),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Row(
        children: [
          const Icon(
            Iconsax.card_pos_copy,
            color: VSPColors.textSecondary,
            size: 18,
          ),
          const SizedBox(width: VSPSpacing.sm),
          Expanded(
            child: Text(
              [
                if (bookingTypeLabel != null) bookingTypeLabel!,
                isArabic
                    ? 'الدفع الإلكتروني فقط. يُؤكد الحجز بعد التحقق من الدفع.'
                    : 'Online payment only. Booking is confirmed after payment verification.',
              ].join('\n'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: VspTypeSize.label,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
