import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../data/models.dart';

/// Banner shown on a booking card when the pitch owner has proposed a rescheduled match time.
class RescheduleActionBanner extends StatefulWidget {
  final Booking booking;

  const RescheduleActionBanner({super.key, required this.booking});

  @override
  State<RescheduleActionBanner> createState() => _RescheduleActionBannerState();
}

class _RescheduleActionBannerState extends State<RescheduleActionBanner> {
  bool _isLoading = false;

  Future<void> _respond(bool accept) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    try {
      final success = await Provider.of<BookingProvider>(
        context,
        listen: false,
      ).respondToReschedule(bookingId: widget.booking.id, accept: accept);
      if (mounted) {
        setState(() => _isLoading = false);
        if (success) {
          VSPFeedback.showSuccess(
            context,
            accept
                ? (isArabic
                      ? 'تم قبول الموعد المقترح.'
                      : 'Proposed time accepted.')
                : (isArabic
                      ? 'تم رفض الموعد المقترح.'
                      : 'Proposed time declined.'),
          );
        } else {
          VSPFeedback.showError(
            context,
            isArabic
                ? 'لم يتم تأكيد التغيير. راجع حالة حجزك قبل المحاولة مرة أخرى.'
                : 'The change was not confirmed. Check your booking status before trying again.',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        VSPFeedback.showError(
          context,
          isArabic
              ? 'حدث خطأ أثناء معالجة الطلب'
              : 'Failed to respond to reschedule',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final proposed = widget.booking.proposedStartTime;
    if (proposed == null) return const SizedBox.shrink();
    final locale = Localizations.localeOf(context).languageCode;
    String format(DateTime time) =>
        '${AppDateFormatter.formatDayMonth(time, locale)} • ${AppDateFormatter.formatTime(time, locale)}';
    return Container(
      padding: const EdgeInsets.all(VSPSpacing.md),
      decoration: BoxDecoration(
        color: VSPColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(VSPRadius.md),
        border: Border.all(color: VSPColors.warning, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Iconsax.clock_copy,
                color: VSPColors.warning,
                size: 20,
              ),
              const SizedBox(width: VSPSpacing.sm),
              Expanded(
                child: Text(
                  isArabic
                      ? ' اقتراح من المالك بنقل موعد المباراة:'
                      : ' Pitch owner proposed a new match time:',
                  style: const TextStyle(
                    color: VSPColors.warning,
                    fontWeight: FontWeight.bold,
                    fontSize: VspTypeSize.bodySmall,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: VspSpace.tight),
          Text(
            '${isArabic ? "الموعد الحالي: " : "Current time: "}${format(widget.booking.startTime)}',
            style: const TextStyle(
              color: VSPColors.textSecondary,
              fontSize: VspTypeSize.label,
            ),
          ),
          const SizedBox(height: VspSpace.tight),
          Text(
            '${isArabic ? "الموعد المقترح: " : "Proposed time: "}${format(proposed)}',
            style: const TextStyle(
              color: VSPColors.textPrimary,
              fontSize: VspTypeSize.label,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: VspSpace.compact),
          if (_isLoading)
            const Center(
              child: SizedBox(
                height: 28,
                width: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: VSPColors.warning,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VSPColors.accent,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => _respond(true),
                    child: Text(
                      isArabic ? ' موافقة على الموعد' : ' Accept New Time',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: VspTypeSize.caption,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: VSPSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VSPColors.surfaceAlt,
                      foregroundColor: VSPColors.textPrimary,
                    ),
                    onPressed: () => _respond(false),
                    child: Text(
                      isArabic ? 'رفض الموعد' : 'Decline new time',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: VspTypeSize.caption,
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
