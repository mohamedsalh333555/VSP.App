import 'package:flutter/material.dart';

import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../data/models.dart';
import '../../../shared/widgets/vsp_back_button.dart';

/// Read-only destination for a notification that refers to one owner booking.
class OwnerBookingNotificationScreen extends StatelessWidget {
  const OwnerBookingNotificationScreen({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final material = MaterialLocalizations.of(context);
    final start = booking.startTime.toLocal();
    final end = booking.endTime.toLocal();
    String dateAndTime(DateTime value) =>
        '${material.formatMediumDate(value)} · '
        '${material.formatTimeOfDay(TimeOfDay.fromDateTime(value))}';
    final status = switch (booking.status) {
      BookingStatus.pending => ar ? 'قيد الانتظار' : 'Pending',
      BookingStatus.confirmed || BookingStatus.upcoming =>
        ar ? 'مؤكد' : 'Confirmed',
      BookingStatus.completed => ar ? 'مكتمل' : 'Completed',
      BookingStatus.noShow => ar ? 'عدم حضور' : 'No-show',
      BookingStatus.cancelled => ar ? 'ملغي' : 'Cancelled',
      BookingStatus.expired => ar ? 'منتهي' : 'Expired',
    };

    return Scaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        leading: const VSPBackButton(),
        title: Text(ar ? 'تفاصيل الحجز' : 'Booking details'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(VSPSpacing.page),
          children: [
            Text(booking.stadiumName, style: Theme.of(context).textTheme.titleLarge),
            ListTile(
              title: Text(ar ? 'حالة الحجز' : 'Booking status'),
              subtitle: Text(status),
            ),
            ListTile(
              title: Text(ar ? 'البداية' : 'Starts'),
              subtitle: Text(dateAndTime(start)),
            ),
            ListTile(
              title: Text(ar ? 'النهاية' : 'Ends'),
              subtitle: Text(dateAndTime(end)),
            ),
            ListTile(
              title: Text(ar ? 'رقم الحجز' : 'Booking reference'),
              subtitle: SelectableText(booking.id, textDirection: TextDirection.ltr),
            ),
          ],
        ),
      ),
    );
  }
}
