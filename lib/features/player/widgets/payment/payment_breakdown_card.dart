import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/paymob_service.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';
import '../../../../data/models.dart';

/// Card showing the full transparent financial breakdown, stadium timing details, and service fees.
class PaymentBreakdownCard extends StatefulWidget {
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
  State<PaymentBreakdownCard> createState() => _PaymentBreakdownCardState();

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
                      color: VSPColors.iconBadgeBg,
                      borderRadius: BorderRadius.circular(VSPRadius.sm),
                    ),
                    child: const Icon(Iconsax.info_circle_copy, color: VSPColors.info, size: 20),
                  ),
                  const SizedBox(width: VSPSpacing.md),
                  Expanded(
                    child: Text(
                      isArabic ? 'تفاصيل الرسوم والعمولة' : 'Fee & Commission Details',
                      style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.title, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: VSPSpacing.lg),
              Text(
                isArabic
                    ? 'تشمل الرسوم عمولة منصة VSP (5% من قيمة الحجز) لتأكيد الحجز الفوري وحماية المواعيد، بالإضافة إلى رسوم المعالجة البنكية لبوابة Paymob المعتمدة.'
                    : 'Fees include the 5% VSP platform fee for instant slot locking and support, plus certified Paymob gateway processing fees.',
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
}

class _PaymentBreakdownCardState extends State<PaymentBreakdownCard> {
  late Future<PaymobFeePolicy?> _policyFuture;

  @override
  void initState() {
    super.initState();
    _policyFuture = PaymobService.fetchFeePolicy();
  }

  void _retry() {
    setState(() {
      _policyFuture = PaymobService.fetchFeePolicy();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = widget.isArabic;
    final amountToPay = widget.amountToPay;
    final isChampionship = widget.isChampionship;

    final String displayStadiumName =
        (widget.bookingDraft.stadiumName.trim().isEmpty || widget.bookingDraft.stadiumName.trim() == 'Mo')
            ? (isArabic ? 'الملعب الرئيسي' : 'Main Pitch')
            : widget.bookingDraft.stadiumName;

    return FutureBuilder<PaymobFeePolicy?>(
      future: _policyFuture,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final policy = snapshot.data;
        final isError = !isLoading && (snapshot.hasError || policy == null);

        return Container(
          padding: const EdgeInsets.all(VSPSpacing.grid2),
          decoration: BoxDecoration(
            color: VSPColors.surface,
            borderRadius: BorderRadius.circular(VSPRadius.card),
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
                    DateFormat('yyyy/MM/dd', 'en').format(widget.bookingDraft.startTime),
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                  ),
                  const SizedBox(width: VspSpace.inset),
                  const Icon(Iconsax.clock_copy, color: VSPColors.textSecondary, size: 14),
                  const SizedBox(width: VspSpace.tight),
                  Text(
                    DateFormat('hh:mm', 'en').format(widget.bookingDraft.startTime) +
                        (widget.bookingDraft.startTime.hour < 12
                            ? (isArabic ? ' ص' : ' AM')
                            : (isArabic ? ' م' : ' PM')),
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                  ),
                ],
              ),
              const Divider(color: VSPColors.divider, height: 20),
              _buildFeeRow(
                label: isChampionship
                    ? (isArabic ? 'رسوم اشتراك البطولة' : 'Championship Entry Fee')
                    : (isArabic ? 'إجمالي سعر حجز الملعب' : 'Stadium Total Price'),
                value: VSPFinancialFormatter.formatCurrency(amountToPay, isArabic: isArabic),
                isBold: false,
              ),
              const SizedBox(height: VSPSpacing.sm),
              if (isLoading)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: VSPColors.accent),
                    ),
                    const SizedBox(width: VSPSpacing.sm),
                    Text(
                      isArabic ? 'جاري احتساب الرسوم من السيرفر...' : 'Calculating server fees...',
                      style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                    ),
                  ],
                )
              else if (isError)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: VSPColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(VSPRadius.sm),
                    border: Border.all(color: VSPColors.error.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Iconsax.warning_2_copy, color: VSPColors.error, size: 16),
                      const SizedBox(width: VSPSpacing.sm),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'تعذر تحميل سياسة الرسوم المعتمدة.'
                              : 'Could not load fee policy.',
                          style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.label),
                        ),
                      ),
                      TextButton(
                        onPressed: _retry,
                        child: Text(
                          isArabic ? 'إعادة المحاولة' : 'Retry',
                          style: const TextStyle(color: VSPColors.accent, fontWeight: FontWeight.bold, fontSize: VspTypeSize.label),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                _buildFeeRow(
                  label: isArabic ? 'عمولة المنصة (5%)' : 'Platform Fee (5%)',
                  value: VSPFinancialFormatter.formatCurrency(
                    policy!.platformFee(amountToPay),
                    isArabic: isArabic,
                    decimals: 2,
                  ),
                  isBold: false,
                  onInfoTap: () => PaymentBreakdownCard.showFeeTransparencyModal(context, isArabic),
                ),
                const SizedBox(height: VspSpace.tight),
                _buildFeeRow(
                  label: isArabic ? 'رسوم بوابة الدفع البنكية' : 'Payment Gateway Fee',
                  value: VSPFinancialFormatter.formatCurrency(
                    policy.gatewayFee(amountToPay),
                    isArabic: isArabic,
                    decimals: 2,
                  ),
                  isBold: false,
                ),
                const SizedBox(height: VspSpace.tight),
                _buildFeeRow(
                  label: isArabic ? 'إجمالي المطلوب دفعه الآن' : 'Total Amount Due Now',
                  value: VSPFinancialFormatter.formatCurrency(
                    policy.total(amountToPay),
                    isArabic: isArabic,
                    decimals: 2,
                  ),
                  isBold: true,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildFeeRow({
    required String label,
    required String value,
    bool isBold = false,
    VoidCallback? onInfoTap,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isBold ? VSPColors.textPrimary : VSPColors.textSecondary,
                    fontSize: isBold ? 14 : 12,
                    fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
              if (onInfoTap != null)
                IconButton(
                  onPressed: onInfoTap,
                  icon: const Icon(
                    Iconsax.info_circle_copy,
                    size: 16,
                    color: VSPColors.info,
                  ),
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  padding: EdgeInsets.zero,
                  tooltip: label,
                ),
            ],
          ),
        ),
        const SizedBox(width: VSPSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: VSPTypography.numericStyle.copyWith(
              color: VSPColors.textPrimary,
              fontSize: isBold ? 16 : 13,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
