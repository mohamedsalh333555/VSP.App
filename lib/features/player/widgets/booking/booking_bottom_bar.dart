import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/components/vsp_button.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/vsp_ui.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';

/// الشريط السفلي المتكامل لشاشة الحجز (الخيارات الإضافية، السعر الإجمالي، وزر التأكيد)
class BookingBottomBar extends StatelessWidget {
  final bool isOpenJoin;
  final bool isPrivate;
  final ValueChanged<bool> onPrivateChanged;
  final int initialPlayersCount;
  final int maxPlayersCount;
  final ValueChanged<int> onPlayersCountChanged;
  final bool hasBallOption;
  final bool isBallRented;
  final ValueChanged<bool> onBallRentedChanged;
  final double ballPrice;
  final double totalPrice;
  final double depositAmount;
  final bool needsDeposit;
  final bool isSlotSelected;
  final bool isLoading;
  final VoidCallback onConfirmPressed;

  const BookingBottomBar({
    super.key,
    required this.isOpenJoin,
    required this.isPrivate,
    required this.onPrivateChanged,
    required this.initialPlayersCount,
    required this.maxPlayersCount,
    required this.onPlayersCountChanged,
    required this.hasBallOption,
    required this.isBallRented,
    required this.onBallRentedChanged,
    required this.ballPrice,
    required this.totalPrice,
    required this.depositAmount,
    required this.needsDeposit,
    required this.isSlotSelected,
    required this.isLoading,
    required this.onConfirmPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return VSPBottomActionBar(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.60,
        ),
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── التجميعية خاصة دائمًا ──
              if (isOpenJoin) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: VSPColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(VSPRadius.md),
                    border: Border.all(color: VSPColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Iconsax.lock_copy,
                        color: VSPColors.accent,
                        size: 20,
                      ),
                      const SizedBox(width: VspSpace.compact),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isArabic
                                  ? 'مباراة خاصة'
                                  : 'Private match',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: VspTypeSize.subtitle,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isArabic
                                  ? 'أنت هتدفع قيمة الحجز كاملة أونلاين. بعد التأكيد تقدر تبعت الرابط أو تنسخ الكود. أصحابك مش هيدفعوا عند الانضمام.'
                                  : 'You pay the full booking online. Once confirmed, you can share the link or copy the code. Invited players do not pay when joining.',
                              style: const TextStyle(
                                color: VSPColors.textSecondary,
                                fontSize: VspTypeSize.caption,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: VSPSpacing.md),
              ],

              // ── عداد اللاعبين المتوفرين معك (خاص بـ OpenJoin) ──
              if (isOpenJoin) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic
                                ? 'إجمالي عدد لاعبي الحجز'
                                : 'Total players in booking',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: VspTypeSize.title,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: VspSpace.hairline),
                          Text(
                            isArabic
                                ? 'يشمل أنت وأي لاعبين ستضيفهم قبل إرسال الدعوة'
                                : 'Includes you and any players you add before sharing the invite',
                            style: const TextStyle(
                              color: VSPColors.textSecondary,
                              fontSize: VspTypeSize.caption,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: VSPSpacing.sm),
                    Container(
                      decoration: BoxDecoration(
                        color: VSPColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(VSPRadius.md),
                        border: Border.all(color: VSPColors.borderLight),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Iconsax.minus_copy,
                              size: 16,
                              color: Colors.white,
                            ),
                            onPressed: initialPlayersCount > 1
                                ? () {
                                    HapticFeedback.selectionClick();
                                    onPlayersCountChanged(
                                      initialPlayersCount - 1,
                                    );
                                  }
                                : null,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '$initialPlayersCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: VspTypeSize.title,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Iconsax.add_copy,
                              size: 16,
                              color: Colors.white,
                            ),
                            onPressed: initialPlayersCount < maxPlayersCount
                                ? () {
                                    HapticFeedback.selectionClick();
                                    onPlayersCountChanged(
                                      initialPlayersCount + 1,
                                    );
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: VSPSpacing.md),
              ],

              // ── خيار إيجار الكرة ──
              if (hasBallOption) ...[
                GestureDetector(
                  onTap: () => onBallRentedChanged(!isBallRented),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isBallRented
                          ? VSPColors.accent.withValues(alpha: 0.12)
                          : VSPColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(VSPRadius.lg),
                      border: Border.all(
                        color: isBallRented
                            ? VSPColors.accent
                            : VSPColors.divider,
                        width: isBallRented ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isArabic
                                    ? 'إيجار كرة / ${VSPFinancialFormatter.formatCurrency(ballPrice, isArabic: true)}'
                                    : 'Ball rental / ${VSPFinancialFormatter.formatCurrency(ballPrice, isArabic: false)}',
                                style: TextStyle(
                                  color: isBallRented
                                      ? Colors.white
                                      : VSPColors.textPrimary,
                                  fontSize: VspTypeSize.subtitle,
                                  fontWeight: FontWeight.bold,
                                ).merge(VSPTypography.numericStyle),
                              ),
                              const SizedBox(height: VspSpace.hairline),
                              Text(
                                isArabic
                                    ? 'دفع رسوم إيجار الكرة في هذا الملعب'
                                    : 'Pay Per Ball At This Pitch',
                                style: const TextStyle(
                                  color: VSPColors.textSecondary,
                                  fontSize: VspTypeSize.caption,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: VspSpace.compact),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isBallRented
                                ? VSPColors.accent
                                : Colors.transparent,
                            border: Border.all(
                              color: isBallRented
                                  ? VSPColors.accent
                                  : VSPColors.textMuted,
                              width: 1.5,
                            ),
                          ),
                          child: isBallRented
                              ? const Icon(
                                  Iconsax.tick_circle_copy,
                                  size: 16,
                                  color: Colors.black,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: VspSpace.inset),
              ],

              LayoutBuilder(
                builder: (context, constraints) {
                  final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                  final stacked = constraints.maxWidth < 340 || scale > 1.2;
                  final amount = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic
                            ? 'سعر الملعب والإضافات'
                            : 'Pitch and extras subtotal',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: VSPColors.textSecondary),
                      ),
                      const SizedBox(height: VspSpace.hairline),
                      Text(
                        VSPFinancialFormatter.formatCurrency(
                          totalPrice,
                          isArabic: isArabic,
                        ),
                        style: VSPTypography.numericStyle.copyWith(
                          color: VSPColors.textPrimary,
                          fontSize: VspTypeSize.headlineLarge,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (totalPrice > 0)
                        Text(
                          isArabic
                              ? '+ 5% عمولة المنصة ورسوم الدفع الإلكتروني'
                              : '+ 5% VSP fee & online payment fees',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: VSPColors.textSecondary),
                        ),
                    ],
                  );
                  final action = VSPPrimaryButton(
                    key: const ValueKey('booking-bottom-confirm'),
                    text: isSlotSelected
                        ? (isArabic ? 'تأكيد الحجز' : 'Confirm booking')
                        : (isArabic ? 'اختر الوقت أولاً' : 'Select Time'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: VSPSpacing.sm,
                    ),
                    isLoading: isLoading,
                    onPressed: (!isSlotSelected || isLoading)
                        ? null
                        : onConfirmPressed,
                  );
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        amount,
                        const SizedBox(height: VSPSpacing.sm),
                        action,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: amount),
                      const SizedBox(width: VSPSpacing.md),
                      Expanded(child: action),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
