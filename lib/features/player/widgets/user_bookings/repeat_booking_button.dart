import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/stadium_provider.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../data/models.dart';
import '../../screens/booking_confirmation_screen.dart';
import '../booking/repeat_booking_suggestion.dart';

class RepeatBookingButton extends StatefulWidget {
  final Booking booking;

  const RepeatBookingButton({super.key, required this.booking});

  @override
  State<RepeatBookingButton> createState() => _RepeatBookingButtonState();
}

class _RepeatBookingButtonState extends State<RepeatBookingButton> {
  bool _opening = false;

  Future<void> _open(RepeatBookingSuggestion suggestion, bool isArabic) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final stadium = await context.read<StadiumProvider>().getStadiumById(
        widget.booking.stadiumId,
      );
      if (!mounted) return;
      if (stadium == null || !stadium.isVerified || stadium.isBlocked) {
        VSPFeedback.showInfo(context, isArabic
            ? 'الملعب مش متاح للحجز دلوقتي.'
            : 'This venue is not currently available to book.');
        return;
      }
      final auth = context.read<AuthProvider>();
      if (auth.isOwner || RepeatBookingSuggestion.fromBooking(
        widget.booking,
        viewerId: auth.currentUser?.id,
        now: DateTime.now(),
      ) == null) {
        return;
      }
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => BookingConfirmationScreen(
          stadium: stadium,
          selectedDate: suggestion.date,
          repeatSuggestion: suggestion,
        ),
      ));
    } catch (_) {
      if (mounted) {
        VSPFeedback.showError(context, isArabic
            ? 'تعذر فتح الحجز. جرب تاني.'
            : 'Could not open the booking. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    if (auth == null || auth.isOwner) return const SizedBox.shrink();
    final suggestion = RepeatBookingSuggestion.fromBooking(
      widget.booking,
      viewerId: auth.currentUser?.id,
      now: DateTime.now(),
    );
    if (suggestion == null) return const SizedBox.shrink();
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton(
        onPressed: _opening ? null : () => _open(suggestion, isArabic),
        child: Text(isArabic
            ? 'احجز نفس الميعاد الأسبوع الجاي'
            : 'Book the same time next week'),
      ),
    );
  }
}
