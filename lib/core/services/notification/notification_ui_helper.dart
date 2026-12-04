import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../ui/tokens/vsp_tokens.dart';
import '../logger_service.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/chat_repository.dart';
import '../../../features/owner/screens/owner_booking_notification_screen.dart';
import '../../../data/models.dart';
import '../../../features/player/screens/match_details_screen.dart';
import '../../../features/player/screens/player_booking_details_screen.dart';
import '../../../features/player/screens/chat_screen.dart';

/// Helper for presenting in-app notification snackbars and performing target screen navigation.
class NotificationUiHelper {
  const NotificationUiHelper._();

  /// Displays foreground in-app floating banner when not currently on the active chat screen.
  static Future<void> showInAppAlert({
    required BuildContext? context,
    required RemoteMessage message,
  }) async {
    if (context == null) return;

    final String? notifBookingId = message.data['bookingId'] ?? message.data['booking_id'];
    if (ChatScreen.activeBookingId != null &&
        (notifBookingId == ChatScreen.activeBookingId || message.data['type'] == 'chat')) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final soundEnabled = prefs.getBool('notif_sound') ?? true;

      if (soundEnabled) {
        HapticFeedback.heavyImpact();
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Iconsax.messages_3_copy, color: Colors.black, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.notification?.title ?? 'New Message',
                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    Text(
                      message.notification?.body ?? '',
                      style: const TextStyle(color: Colors.black, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          backgroundColor: VSPColors.accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      VSPLogger.e('Error showing in-app alert snackbar', e);
    }
  }

  /// Navigates to the chat screen for a given booking ID.
  static Future<void> navigateToChat(BuildContext context, String bookingId, {BookingRepository? repository}) async {
    try {
      final repo = repository ?? SupabaseBookingRepository();
      final booking = await repo.getBookingById(bookingId);
      if (booking == null || !context.mounted) return;

      final auth = Provider.of<AuthProvider>(context, listen: false);
      final userId = auth.currentUser?.id;
      if (userId == null) return;

      final otherUserId = <String>[
        booking.ownerId,
        booking.createdByUserId,
        ...booking.joinedUserIds,
      ].firstWhere(
        (id) => id.isNotEmpty && id != userId,
        orElse: () => '',
      );

      if (otherUserId.isEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => booking.bookingType == BookingType.openJoin
              ? MatchDetailsScreen(bookingId: booking.id)
              : PlayerBookingDetailsScreen(booking: booking)),
        );
        return;
      }

      final chat = await ChatRepository().getOrCreateDirectChat(
        otherUserId: otherUserId,
        isArabic: Localizations.localeOf(context).languageCode == 'ar',
        contextType: booking.bookingType == BookingType.challenge ? 'challenge' : 'booking',
        contextId: booking.id,
      );

      if (!context.mounted) return;
      final conversationId = chat['id']?.toString();
      if (conversationId == null || conversationId.isEmpty) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            booking: booking,
            conversationId: conversationId,
            otherUserId: otherUserId,
          ),
        ),
      );
    } catch (e) {
      VSPLogger.e('Error navigating to chat', e);
    }
  }

  /// Local booking reminders historically sent their reference as 'id'.
  static String? bookingIdFromPayload(Map<String, dynamic> data) {
    final type = data['type']?.toString().trim().toLowerCase();
    for (final candidate in [
      data['bookingId'],
      data['booking_id'],
      if (type == 'booking') data['id'],
    ]) {
      final id = candidate?.toString().trim();
      if (id != null && id.isNotEmpty) return id;
    }
    return null;
  }

  /// Opens the referenced booking instead of a role's generic booking list.
  static Future<void> navigateToBooking(
    BuildContext context,
    String bookingId, {
    BookingRepository? repository,
  }) async {
    try {
      final repo = repository ?? SupabaseBookingRepository();
      final booking = await repo.getBookingById(bookingId);
      if (!context.mounted) return;
      if (booking == null || booking.id != bookingId) {
        _showBookingUnavailable(context);
        return;
      }

      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.isOwner && auth.currentUser?.id != booking.ownerId) {
        _showBookingUnavailable(context);
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => auth.isOwner
              ? OwnerBookingNotificationScreen(booking: booking)
              : booking.bookingType == BookingType.openJoin &&
                      booking.status != BookingStatus.cancelled &&
                      booking.status != BookingStatus.expired
                  ? MatchDetailsScreen(bookingId: booking.id)
                  : PlayerBookingDetailsScreen(booking: booking),
        ),
      );
    } catch (e) {
      VSPLogger.e('Error navigating to booking', e);
      if (context.mounted) _showBookingUnavailable(context);
    }
  }

  static void _showBookingUnavailable(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(ar
            ? 'الحجز غير متاح حاليًا.'
            : 'This booking is currently unavailable.'),
      ),
    );
  }
}
