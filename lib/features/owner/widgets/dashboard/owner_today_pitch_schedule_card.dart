import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';
import '../owner_booking_sheet.dart';

/// كارت جدول "ملعبك النهارده" التشغيلي الفوري بالنقط الملونة (فحمي وأخضر نيون)
class OwnerTodayPitchScheduleCard extends StatelessWidget {
  final List<Booking> allBookings;
  final List<Stadium> stadiums;
  final String selectedStadiumFilter;
  final bool isArabic;
  final VoidCallback onNavigateToBookings;

  const OwnerTodayPitchScheduleCard({
    super.key,
    required this.allBookings,
    required this.stadiums,
    required this.selectedStadiumFilter,
    required this.isArabic,
    required this.onNavigateToBookings,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    // 1. استخراج حجوزات اليوم الحالي (مع استبعاد الملغي وتطبيق فلتر الملعب)
    final todayBookings = allBookings.where((b) {
      if (b.status == BookingStatus.cancelled ||
          b.status == BookingStatus.expired ||
          b.status == BookingStatus.completed ||
          b.status == BookingStatus.noShow ||
          !b.endTime.isAfter(now)) {
        return false;
      }
      if (selectedStadiumFilter != 'all' && b.stadiumId != selectedStadiumFilter) {
        return false;
      }
      final maintenance = b.bookingType == BookingType.maintenance;
      final confirmed = b.status == BookingStatus.confirmed || b.status == BookingStatus.upcoming;
      if (!maintenance && (!confirmed || !b.isPaid && b.paymentStatus != 'paid')) return false;
      return !b.startTime.isAfter(now) || DateUtils.isSameDay(b.startTime.toLocal(), now);
    }).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── عنوان القسم: ملعبك النهارده ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                isArabic ? 'المواعيد الحالية والقادمة' : 'Current & upcoming slots',
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.body,
                  fontWeight: FontWeight.w700,
                ),
              );
              final viewAll = TextButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onNavigateToBookings();
                },
                child: Text(
                  isArabic ? 'عرض الكل' : 'View All',
                  style: const TextStyle(
                    color: VSPColors.accent,
                    fontSize: VspTypeSize.label,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
              if (constraints.maxWidth < 310 &&
                  MediaQuery.textScalerOf(context).scale(1) > 1.25) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    Align(alignment: AlignmentDirectional.centerEnd, child: viewAll),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: VSPSpacing.sm),
                  viewAll,
                ],
              );
            },
          ),
        ),

        // ── قائمة مواعيد اليوم ──
        if (todayBookings.isEmpty)
          _buildEmptyTodayState(context)
        else
          ...todayBookings.take(5).map((b) => _buildBookingRow(context, b)),
      ],
    );
  }

  Widget _buildBookingRow(BuildContext context, Booking booking) {
    final isPending = booking.status == BookingStatus.pending ||
        booking.paymentStatus == 'pending' ||
        booking.paymentStatus == 'unpaid';

    final isConfirmed = booking.status == BookingStatus.confirmed ||
        booking.isPaid ||
        booking.paymentStatus == 'paid';

    final Color dotColor = isPending
        ? VSPColors.warning // برتقالي هادئ للمنتظر
        : (isConfirmed ? VSPColors.accent : VSPColors.textMuted);

    final now = DateTime.now();
    final isCurrent = !booking.startTime.isAfter(now) && booking.endTime.isAfter(now) && isConfirmed && !isPending;
    final String statusLabel = booking.bookingType == BookingType.maintenance
        ? (isArabic ? 'صيانة' : 'Maintenance')
        : isCurrent ? (isArabic ? 'موعد جارٍ' : 'Scheduled now') : isPending
        ? (isArabic ? 'في انتظار الدفع' : 'Awaiting Payment')
        : (isConfirmed ? (isArabic ? 'مؤكد' : 'Confirmed') : (isArabic ? 'غير مؤكد' : 'Unconfirmed'));

    final Color statusColor = isPending
        ? VSPColors.warning
        : VSPColors.textSecondary;

    // استخراج الاسم وتوقيت الحجز
    final formatter = DateFormat('h:mm a', isArabic ? 'ar' : 'en');
    final timeStr = '${formatter.format(booking.startTime.toLocal())} – ${formatter.format(booking.endTime.toLocal())}';
    final matching = stadiums.where((s) => s.id == booking.stadiumId);
    final stadiumName = matching.isEmpty ? null : matching.first.name;
    final partyName = booking.bookingType == BookingType.maintenance
        ? (isArabic ? 'مغلق للصيانة' : 'Closed for maintenance')
        : booking.playerTeamName ?? booking.hostName ?? (isArabic ? 'حجز ملعب' : 'Booking');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: VSPColors.surface, // #18181B الفحمي
        borderRadius: BorderRadius.circular(VSPRadius.md),
        border: Border.all(color: VSPColors.divider, width: 1.0),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(VSPRadius.md),
          onTap: () {
            HapticFeedback.lightImpact();
            if (stadiums.isEmpty) {
              onNavigateToBookings();
              return;
            }

            final matching = stadiums.where((s) => s.id == booking.stadiumId);
            if (matching.isEmpty) {
              onNavigateToBookings();
              return;
            }
            final stadium = matching.first;

            showOwnerBookingModal(
              context: context,
              isEdit: true,
              slot: {
                'booking': booking,
                'name': booking.playerTeamName ?? booking.hostName ?? '',
                'slotTime': booking.startTime,
                'price': booking.totalPrice,
                'status': booking.isPaid ? 'booked' : 'pending',
              },
              selectedStadium: stadium,
              baseDate: booking.startTime,
              selectedDayIndex: 0,
              parentContext: context,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                // النقطة الملونة الذكية
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: VspSpace.compact),

                // الساعة واسم الحاجز
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final details = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(partyName, style: const TextStyle(color: VSPColors.textPrimary, fontSize: VspTypeSize.body, fontWeight: FontWeight.w700),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 3),
                          Text(timeStr, style: Theme.of(context).textTheme.bodySmall),
                          if (stadiumName != null && stadiums.length > 1)
                            Text(stadiumName, style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      );
                      final status = Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: VspTypeSize.label,
                          fontWeight: isPending ? FontWeight.w800 : FontWeight.w600,
                        ),
                      );
                      if (constraints.maxWidth < 260 &&
                          MediaQuery.textScalerOf(context).scale(1) > 1.25) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [details, const SizedBox(height: VSPSpacing.xs), status],
                        );
                      }
                      return Row(children: [
                        Expanded(child: details),
                        const SizedBox(width: VSPSpacing.sm),
                        Flexible(child: status),
                      ]);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyTodayState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.md),
        border: Border.all(color: VSPColors.divider),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: VSPColors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: VspSpace.compact),
              Expanded(child: Text(
                isArabic ? 'لا توجد حجوزات مقررة لباقي اليوم' : 'No bookings scheduled for today',
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.bodySmall,
                  fontWeight: FontWeight.w600,
                ),
              )),
              const Text('—', style: TextStyle(color: VSPColors.textSecondary)),
            ],
          ),
          const SizedBox(height: VspSpace.inset),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                onNavigateToBookings();
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: VSPColors.divider),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(VSPRadius.sm),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: Text(
                isArabic ? 'إدارة المواعيد' : 'Manage schedule',
                style: const TextStyle(
                  color: VSPColors.accent,
                  fontSize: VspTypeSize.bodySmall,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
