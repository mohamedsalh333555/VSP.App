import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/paymob_service.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';

/// Card showing the full transparent financial breakdown, stadium timing details, and service fees.
class PaymentBreakdownCard extends StatelessWidget {
  final BookingDraft bookingDraft;
  final bool isChampionship;
  final bool hasDeposit;
  final double amountToPay;
  final bool isArabic;

  const PaymentBreakdownCard({
    super.key,
    required this.bookingDraft,
    required this.isChampionship,
    required this.hasDeposit,
    required this.amountToPay,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PaymobFeePolicy?>(
      future: PaymobService.fetchFeePolicy(),
      builder: (context, snapshot) {
        final policy = snapshot.data;
        final double platformFeeAmount = policy?.platformFee(amountToPay) ?? 0;
        final double gatewayFeeAmount = policy?.gatewayFee(amountToPay) ?? 0;
        final double totalWithFees = policy?.total(amountToPay) ?? amountToPay;

    final String displayStadiumName =
        (bookingDraft.stadiumName.trim().isEmpty || bookingDraft.stadiumName.trim() == 'Mo')
            ? (isArabic ? 'الملعب الرئيسي' : 'Main Pitch')
            : bookingDraft.stadiumName;

    return Container(
      padding: const EdgeInsets.all(VSPSpacing.lg),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.xl),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(isChampionship ? Iconsax.cup_copy : Iconsax.building_copy,
                  color: VSPColors.textSecondary, size: 16),
              const SizedBox(width: VspSpace.compact),
              Expanded(
                child: Text(
                  displayStadiumName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.subtitle),
                ),
              ),
            ],
          ),
          const SizedBox(height: VSPSpacing.sm),
          Row(
            children: [
              const Icon(Iconsax.calendar_1_copy, color: VSPColors.textSecondary, size: 14),
              const SizedBox(width: VSPSpacing.sm),
              Text(
                DateFormat('yyyy/MM/dd').format(bookingDraft.startTime),
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
              ),
              const SizedBox(width: VspSpace.inset),
              const Icon(Iconsax.clock_copy, color: VSPColors.textSecondary, size: 14),
              const SizedBox(width: VspSpace.tight),
              Text(
                DateFormat('hh:mm a').format(bookingDraft.startTime),
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
              ),
            ],
          ),
          const Divider(color: VSPColors.divider, height: 20),
          _buildFeeRow(
            label: isChampionship
                ? (isArabic ? 'رسوم اشتراك البطولة' : 'Championship Entry Fee')
                : (hasDeposit
                    ? (isArabic ? 'عربون حجز الملعب' : 'Stadium Deposit')
                    : (isArabic ? 'إجمالي سعر حجز الملعب' : 'Stadium Total Price')),
            value: '${amountToPay.toInt()} ${isArabic ? 'ج.م' : 'EGP'}',
            isBold: false,
          ),
          const SizedBox(height: VspSpace.tight),
          _buildFeeRow(
            label: isArabic ? 'عمولة المنصة (5%)' : 'Platform Fee (5%)',
            value: '${platformFeeAmount.toStringAsFixed(1)} ${isArabic ? 'ج.م' : 'EGP'}',
            isBold: false,
            onInfoTap: () => showFeeTransparencyModal(context, isArabic),
          ),
          const SizedBox(height: VspSpace.tight),
          _buildFeeRow(
            label: isArabic ? 'رسوم بوابة الدفع البنكية' : 'Payment Gateway Fee',
            value: '${gatewayFeeAmount.toStringAsFixed(1)} ${isArabic ? 'ج.م' : 'EGP'}',
            isBold: false,
          ),
          const SizedBox(height: VspSpace.tight),
          _buildFeeRow(
            label: isArabic ? 'إجمالي المطلوب دفعه الآن' : 'Total Amount Due Now',
            value: '${totalWithFees.toStringAsFixed(1)} ${isArabic ? 'ج.م' : 'EGP'}',
            isBold: true,
          ),
          if (hasDeposit && (bookingDraft.totalPrice - amountToPay) > 0) ...[
            const SizedBox(height: VspSpace.tight),
            _buildFeeRow(
              label: isArabic ? 'المتبقي وسداده كاش بالملعب' : 'Remaining Pay at Pitch',
              value: '${(bookingDraft.totalPrice - amountToPay).toInt()} ${isArabic ? 'ج.م' : 'EGP'}',
            ),
          ],
        ],
      ),
        );
      },
    );
  }

  static void showFeeTransparencyModal(BuildContext context, bool isArabic) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSPColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(VSPSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VSPColors.divider,
                    borderRadius: BorderRadius.circular(VspCorner.track),
                  ),
                ),
              ),
              const SizedBox(height: VSPSpacing.lg),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(VSPSpacing.sm),
                    decoration: BoxDecoration(
                      color: VSPColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(VspCorner.compact),
                    ),
                    child: const Icon(Iconsax.info_circle_copy, color: VSPColors.accent, size: 20),
                  ),
                  const SizedBox(width: VSPSpacing.md),
                  Text(
                    isArabic ? 'تفاصيل المصاريف الإدارية' : 'Administrative Fee Details',
                    style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.title, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: VSPSpacing.lg),
              Text(
                isArabic
                    ? 'تشمل المصاريف الإدارية تأكيد الحجز الفوري، ومصاريف المعاملات البنكية المعتمدة، والدعم الفني المباشر على مدار الساعة.'
                    : 'Administrative fees cover instant booking confirmation, certified banking processing, and 24/7 customer support.',
                style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.body, height: 1.6),
              ),
              const SizedBox(height: VSPSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VSPColors.accent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(isArabic ? 'فهمت ذلك' : 'Got it', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeeRow({
    required String label,
    required String value,
    bool isBold = false,
    VoidCallback? onInfoTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isBold ? Colors.white : VSPColors.textSecondary,
                fontSize: isBold ? 13 : 11,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (onInfoTap != null) ...[
              const SizedBox(width: VspSpace.tight),
              GestureDetector(
                onTap: onInfoTap,
                child: const Icon(
                  Iconsax.info_circle_copy,
                  size: 14,
                  color: VSPColors.accent,
                ),
              ),
            ],
          ],
        ),
        Text(
          value,
          style: TextStyle(
            color: isBold ? VSPColors.accent : Colors.white,
            fontSize: isBold ? 14 : 11,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
