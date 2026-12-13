import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';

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
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        VSPSpacing.xl,
        VSPSpacing.md,
        VSPSpacing.xl,
        bottomPadding > 0 ? bottomPadding + 14 : VSPSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        border: const Border(top: BorderSide(color: VSPColors.divider, width: 1.5)),
        boxShadow: VSPShadow.mediumList,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── التجميعية خاصة دائمًا ──
          if (isOpenJoin) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: VSPColors.surfaceAlt,
                borderRadius: BorderRadius.circular(VSPRadius.md),
                border: Border.all(color: VSPColors.borderLight),
              ),
              child: Row(
                children: [
                  const Icon(Iconsax.lock_copy, color: VSPColors.accent, size: 20),
                  const SizedBox(width: VspSpace.compact),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'حجز تجميعي خاص' : 'Private Collective Booking',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: VspTypeSize.subtitle,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isArabic
                              ? 'بعد دفع قيمة الحجز كاملة أونلاين وتأكيدها ستحصل على رابط وكود لإرسالهما لمن تريد'
                              : 'After full online payment is confirmed, you will get a link and code to send to invited players.',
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'إجمالي عدد لاعبي الحجز' : 'Total players in booking',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: VspTypeSize.title,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: VspSpace.hairline),
                    Text(
                      isArabic ? 'يشمل أنت وأي لاعبين ستضيفهم قبل إرسال الدعوة' : 'Includes you and any players you add before sharing the invite',
                      style: const TextStyle(
                        color: VSPColors.textSecondary,
                        fontSize: VspTypeSize.caption,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    color: VSPColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(VSPRadius.md),
                    border: Border.all(color: VSPColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Iconsax.minus_copy, size: 16, color: Colors.white),
                        onPressed: initialPlayersCount > 1
                            ? () {
                                HapticFeedback.selectionClick();
                                onPlayersCountChanged(initialPlayersCount - 1);
                              }
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '$initialPlayersCount',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.title),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Iconsax.add_copy, size: 16, color: Colors.white),
                        onPressed: initialPlayersCount < maxPlayersCount
                            ? () {
                                HapticFeedback.selectionClick();
                                onPlayersCountChanged(initialPlayersCount + 1);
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isBallRented ? VSPColors.accent.withValues(alpha: 0.12) : VSPColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(VSPRadius.lg),
                  border: Border.all(
                    color: isBallRented ? VSPColors.accent : VSPColors.divider,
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
                            isArabic ? 'إيجار كرة / ${ballPrice.toInt()} ج.م' : 'Ball / ${ballPrice.toInt()}eg',
                            style: TextStyle(
                              color: isBallRented ? Colors.white : VSPColors.textPrimary,
                              fontSize: VspTypeSize.subtitle,
                              fontWeight: FontWeight.bold,
                            ).merge(VSPTypography.numericStyle),
                          ),
                          const SizedBox(height: VspSpace.hairline),
                          Text(
                            isArabic ? 'دفع رسوم إيجار الكرة في هذا الملعب' : 'Pay Per Ball At This Pitch',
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
                        color: isBallRented ? VSPColors.accent : Colors.transparent,
                        border: Border.all(
                          color: isBallRented ? VSPColors.accent : VSPColors.textMuted,
                          width: 1.5,
                        ),
                      ),
                      child: isBallRented
                          ? const Icon(Iconsax.tick_circle_copy, size: 16, color: Colors.black)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: VspSpace.inset),
          ],

          // ── السعر الإجمالي وزر تأكيد الحجز ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isArabic ? 'المبلغ المطلوب' : 'Amount due',
                    style: const TextStyle(
                      color: VSPColors.textSecondary,
                      fontSize: VspTypeSize.caption,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: VspSpace.hairline),
                  Text(
                    '${totalPrice.toInt()} ${isArabic ? "ج.م" : "EGP"}',
                    style: VSPTypography.numericStyle.copyWith(
                      color: VSPColors.textPrimary,
                      fontSize: VspTypeSize.headlineLarge,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  if (totalPrice > 0)
                    Text(
                      isArabic
                          ? '+ 5% عمولة المنصة ورسوم الدفع الإلكتروني'
                          : '+ 5% VSP fee & online payment fees',
                      style: const TextStyle(
                        color: VSPColors.textSecondary,
                        fontSize: VspTypeSize.caption,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
                ),
              ),
              const SizedBox(width: VSPSpacing.md),
              Expanded(
                flex: 5,
                child: SizedBox(
                  height: VSPSize.buttonHeight,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSlotSelected ? VSPColors.accent : VSPColors.surfaceAlt,
                      foregroundColor: isSlotSelected ? Colors.black : VSPColors.textMuted,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.sm),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(VSPRadius.button),
                      ),
                      overlayColor: VSPStates.pressedOverlay(),
                    ),
                    onPressed: (!isSlotSelected || isLoading) ? null : onConfirmPressed,
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                          )
                        : Text(
                            isSlotSelected
                                ? (isArabic ? 'تأكيد الحجز' : 'Confirm booking')
                                : (isArabic ? 'اختر الوقت أولاً' : 'Select Time'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isSlotSelected ? Colors.black : VSPColors.textMuted,
                              fontSize: VspTypeSize.body,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
