import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../ui/tokens/vsp_tokens.dart';
import '../../utils/vsp_feedback.dart';
import '../logger_service.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/chat_repository.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../../features/owner/screens/owner_ledger_screen.dart';
import '../../../data/models.dart';
import '../../../features/player/screens/match_details_screen.dart';
import '../../../features/player/screens/player_booking_details_screen.dart';
import '../../../features/player/screens/chat_screen.dart';

/// Helper for presenting in-app notification snackbars and performing target screen navigation.
class NotificationUiHelper {
  const NotificationUiHelper._();

  static final _activeBookingRoutes = <(String, String)>{};

  static bool isRescheduleRequest(String? type) => const {
    'reschedule_request',
    'reschedule_requested',
    'booking_reschedule_request',
  }.contains(type?.trim().toLowerCase());

  static int inboxPriority(AppNotification notification) {
    if (notification.isRead) return 2;
    final type = notification.type.trim().toLowerCase();
    if (isRescheduleRequest(type) || const {
      'challenge',
      'match_result_pending',
      'stadium_verification_needed',
      'no_show_dispute',
    }.contains(type)) {
      return 0;
    }
    return 1;
  }


  static bool _mayViewBooking(Booking booking, String userId, bool isOwner) {
    if (isOwner) return booking.ownerId == userId;
    return booking.createdByUserId == userId ||
        booking.joinedUserIds.contains(userId);
  }

  static bool _sameSession(
    BuildContext context,
    AuthProvider auth,
    String userId,
    bool owner,
  ) => context.mounted && auth.currentUser?.id == userId && auth.isOwner == owner;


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

      if (!context.mounted) return;
      final recipient = message.data['recipient_user_id']?.toString();
      if (recipient == null || context.read<AuthProvider?>()?.currentUser?.id != recipient) {
        return;
      }
      if (soundEnabled) {
        HapticFeedback.heavyImpact();
      }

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
  static Future<void> navigateToChat(
    BuildContext context,
    String bookingId, {
    BookingRepository? repository,
  }) async {
    final auth = context.read<AuthProvider?>();
    if (auth == null) return;
    final userId = auth.currentUser?.id;
    if (userId == null || bookingId.trim().isEmpty) return;
    final owner = auth.isOwner;
    final key = (userId, bookingId);
    if (!_activeBookingRoutes.add(key)) return;
    try {
      final repo = repository ?? SupabaseBookingRepository();
      final booking = await repo.getBookingById(bookingId);
      if (!context.mounted || !_sameSession(context, auth, userId, owner) ||
          booking == null || booking.id != bookingId ||
          !_mayViewBooking(booking, userId, owner)) {
        return;
      }

      final otherUserId = <String>[
        booking.ownerId,
        booking.createdByUserId,
        ...booking.joinedUserIds,
      ].firstWhere(
        (id) => id.isNotEmpty && id != userId,
        orElse: () => '',
      );

      if (otherUserId.isEmpty) {
        await Navigator.push(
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

      if (!context.mounted || !_sameSession(context, auth, userId, owner)) return;
      final conversationId = chat['id']?.toString();
      if (conversationId == null || conversationId.isEmpty) return;

      await Navigator.push(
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
    } finally {
      _activeBookingRoutes.remove(key);
    }
  }

  /// Rechecks the booking and signed-in actor before opening an exact record.
  static Future<void> navigateToBooking(
    BuildContext context,
    String bookingId, {
    BookingRepository? repository,
    bool isRescheduleRequest = false,
  }) async {
    final auth = context.read<AuthProvider?>();
    if (auth == null) return;
    final userId = auth.currentUser?.id;
    if (userId == null || bookingId.trim().isEmpty) return;
    final owner = auth.isOwner;
    final key = (userId, bookingId);
    if (!_activeBookingRoutes.add(key)) return;
    try {
      final repo = repository ?? SupabaseBookingRepository();
      final booking = await repo.getBookingById(bookingId);
      if (!context.mounted || !_sameSession(context, auth, userId, owner)) return;
      if (booking == null || booking.id != bookingId ||
          !_mayViewBooking(booking, userId, owner)) {
        _bookingUnavailable(context);
        return;
      }
      if (isRescheduleRequest &&
          (booking.rescheduleStatus == 'accepted' ||
           booking.rescheduleStatus == 'rejected' ||
           booking.status == BookingStatus.cancelled)) {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(ar ? 'تم التعامل مع الطلب' : 'This request has already been handled'),
        ));
      }
      if (owner) {
        await _showOwnerBooking(context, booking, userId);
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => booking.bookingType == BookingType.openJoin
                ? MatchDetailsScreen(bookingId: booking.id)
                : PlayerBookingDetailsScreen(booking: booking),
          ),
        );
      }
    } catch (e) {
      VSPLogger.e('Error navigating to booking', e);
      if (context.mounted && _sameSession(context, auth, userId, owner)) _bookingUnavailable(context);
    } finally {
      _activeBookingRoutes.remove(key);
    }
  }

  static void _bookingUnavailable(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      content: Text(ar ? 'تفاصيل الحجز مش متاحة دلوقتي' : 'Booking details are not available right now'),
    ));
  }

  static Future<void> _showOwnerBooking(
    BuildContext context,
    Booking booking,
    String ownerId,
  ) async {
    final auth = context.read<AuthProvider>();
    await showDialog<void>(
      context: context,
      builder: (_) => ListenableBuilder(
        listenable: auth,
        builder: (dialogContext, _) {
        final labels = AppLocalizations.of(dialogContext)!;
        final material = MaterialLocalizations.of(dialogContext);
        final ar = Localizations.localeOf(dialogContext).languageCode == 'ar';
        final allowed = auth.isOwner && auth.currentUser?.id == ownerId;
        final start = booking.startTime.toLocal();
        final end = booking.endTime.toLocal();
        final status = switch (booking.status) {
          BookingStatus.confirmed || BookingStatus.upcoming => labels.confirmed,
          BookingStatus.pending => labels.pending,
          BookingStatus.completed => labels.completed,
          BookingStatus.cancelled => ar ? 'ملغي' : 'Cancelled',
          BookingStatus.expired => ar ? 'منتهي' : 'Expired',
          BookingStatus.noShow => ar ? 'لم يحضر' : 'No show',
        };
        return AlertDialog(
          scrollable: true,
          title: Text(labels.bookingDetailsTitle),
          content: allowed
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(booking.stadiumName, key: const ValueKey('notification-booking-stadium')),
                    const SizedBox(height: VSPSpacing.sm),
                    Text(material.formatFullDate(start)),
                    Text('${material.formatTimeOfDay(TimeOfDay.fromDateTime(start))} – '
                         '${material.formatTimeOfDay(TimeOfDay.fromDateTime(end))}'),
                    const SizedBox(height: VSPSpacing.sm),
                    Text(status),
                  ],
                )
              : Text(ar ? 'تفاصيل الحجز مش متاحة دلوقتي' : 'Booking details are not available right now'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(labels.close),
            ),
          ],
        );
        },
      ),
    );
  }

  /// Navigates to championship details and reports async/sync route failures cleanly.
  static Future<void> navigateToChampionship(
    BuildContext context,
    String championshipId,
  ) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (championshipId.trim().isEmpty) {
      VSPFeedback.showError(
        context,
        isArabic
            ? 'تعذر فتح تفاصيل البطولة حالياً'
            : 'Unable to open championship details right now',
      );
      return;
    }
    try {
      await GoRouter.of(context).push('/championship/$championshipId');
    } catch (e, stack) {
      VSPLogger.e('Error navigating to championship $championshipId', e, stack);
      if (context.mounted) {
        VSPFeedback.showError(
          context,
          isArabic
              ? 'تعذر فتح تفاصيل البطولة حالياً'
              : 'Unable to open championship details right now',
        );
      }
    }
  }

  /// Navigates to OwnerLedgerScreen only when a valid authenticated owner session is loaded.
  static Future<void> navigateToOwnerLedger(
    BuildContext context, {
    bool useRouter = false,
  }) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (auth.isInitializing ||
        (auth.isAuthenticated &&
            auth.userModel == null &&
            !auth.hasDataFetchError &&
            !auth.isGhostUser)) {
      VSPFeedback.showInfo(
        context,
        isArabic
            ? 'جاري التحقق من بيانات الحساب، حاول مرة أخرى بعد لحظة'
            : 'Verifying account permissions, please try again shortly',
      );
      return;
    }

    if (!auth.isAuthenticated || auth.userModel == null || !auth.isOwner) {
      VSPFeedback.showError(
        context,
        isArabic
            ? 'هذه الصفحة مخصصة لمالكي الملاعب فقط'
            : 'This section is restricted to stadium owners',
      );
      return;
    }

    try {
      if (useRouter) {
        await GoRouter.of(context).push('/owner-ledger');
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OwnerLedgerScreen()),
        );
      }
    } catch (e, stack) {
      VSPLogger.e('Error navigating to owner ledger', e, stack);
      if (context.mounted) {
        VSPFeedback.showError(
          context,
          isArabic
              ? 'تعذر فتح السجل المالي حالياً'
              : 'Unable to open financial ledger right now',
        );
      }
    }
  }
}
