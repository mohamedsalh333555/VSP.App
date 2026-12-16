import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../features/player/screens/notifications_center_screen.dart';
import '../../features/player/screens/chat_screen.dart';
import '../providers/auth_provider.dart';
import '../config/app_env.dart';
import '../services/logger_service.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models.dart';
import '../repositories/notification_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification/notification_filter_service.dart';
import 'notification/notification_ui_helper.dart';
import 'notification/notification_token_lifecycle.dart';

class NotificationService {
 static final NotificationService _instance = NotificationService._internal();
 factory NotificationService() => _instance;
 NotificationService._internal();

 FirebaseMessaging get _firebaseMessaging => FirebaseMessaging.instance;
 final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
 StreamSubscription<AuthState>? _authStateSubscription;
 StreamSubscription<String>? _tokenRefreshSubscription;
 StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
 StreamSubscription<RemoteMessage>? _openedMessageSubscription;
 String? _latestFcmToken;
 final _tokenLifecycle = NotificationTokenLifecycle();

 Future<void> dispose() async {
   await _authStateSubscription?.cancel();
   _authStateSubscription = null;
   await _tokenRefreshSubscription?.cancel();
   _tokenRefreshSubscription = null;
   await _foregroundMessageSubscription?.cancel();
   _foregroundMessageSubscription = null;
   await _openedMessageSubscription?.cancel();
   _openedMessageSubscription = null;
   stopRealtimeNotificationsListener();
 }

 Future<String?> getToken() async {
   if (kIsWeb || AppEnv.isDemo) return null;
   try {
     NotificationSettings settings = await _firebaseMessaging.getNotificationSettings();
     if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
       settings = await _firebaseMessaging.requestPermission(alert: true, badge: true, sound: true);
     }
     if (settings.authorizationStatus == AuthorizationStatus.authorized ||
         settings.authorizationStatus == AuthorizationStatus.provisional) {
       return await _firebaseMessaging.getToken();
     }
     VSPLogger.w('Notification permission is disabled/declined; no repeated prompt.');
     return null;
   } catch (e) {
     VSPLogger.w('Failed to get notifications token: $e');
     return null;
   }
 }

 GlobalKey<NavigatorState>? _navigatorKey;
 final _seenDeliveryIds = <(String, String)>{};
 bool _claimDelivery(String userId, Object? rawId) {
   final rowId = rawId?.toString().trim();
   if (rowId == null || rowId.isEmpty) return true;
   final key = (userId, rowId);
   if (!_seenDeliveryIds.add(key)) return false;
   if (_seenDeliveryIds.length > 256) {
     _seenDeliveryIds.remove(_seenDeliveryIds.first);
   }
   return true;
 }

 bool _isCurrentUser(String userId) =>
     Supabase.instance.client.auth.currentUser?.id == userId;

 bool _matchesRecipient(Map<String, dynamic> data, String userId) =>
     data['recipient_user_id']?.toString() == userId;


 Future<void> _storeDeviceToken(String userId, String token) async {
   if (token.trim().isEmpty) return;
   final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
   await Supabase.instance.client.from('user_device_tokens').upsert({
     'token': token.trim(),
     'user_id': userId,
     'platform': platform,
     'updated_at': DateTime.now().toUtc().toIso8601String(),
   }, onConflict: 'token');
 }

 Future<void> _registerTokenForUser(String userId, String token) =>
     _tokenLifecycle.register(userId, token,
       isCurrent: () => _isCurrentUser(userId),
       store: (value) => _storeDeviceToken(userId, value));

 Future<void> registerCurrentDevice(String userId) async {
   if (kIsWeb || AppEnv.isDemo || _tokenLifecycle.isClosing(userId)) return;
   final token = _latestFcmToken ?? await getToken();
   if (token != null) await _registerTokenForUser(userId, token);
 }

 Future<void> detachCurrentDevice(String userId) async {
   if (kIsWeb || AppEnv.isDemo) return;
   await _tokenLifecycle.detach(userId,
     currentToken: () async {
       try {
         return _latestFcmToken ?? await _firebaseMessaging.getToken();
       } catch (_) {
         return _latestFcmToken;
       }
     },
     remove: (tokens) async {
       if (!_isCurrentUser(userId)) return;
       final client = Supabase.instance.client;
       await client.from('user_device_tokens').delete()
           .eq('user_id', userId).inFilter('token', tokens.toList());
       await client.from('users').update({'fcm_token': null})
           .eq('id', userId).inFilter('fcm_token', tokens.toList());
     });
 }

 Future<void> initialize(GlobalKey<NavigatorState> navKey) async {
   _navigatorKey = navKey;
   if (kIsWeb) return;
   try {
     _latestFcmToken = await getToken();
     final user = Supabase.instance.client.auth.currentUser;
     if (_latestFcmToken != null && user != null) await _registerTokenForUser(user.id, _latestFcmToken!);
   } catch (e) {
     VSPLogger.w('Failed to initialize FCM token: $e');
   }

   _authStateSubscription ??= Supabase.instance.client.auth.onAuthStateChange.listen((authState) async {
     if (authState.event == AuthChangeEvent.signedOut) {
       _tokenLifecycle.confirmSignedOut();
       return;
     }
     final user = authState.session?.user ?? Supabase.instance.client.auth.currentUser;
     if (user == null) return;
     try {
       final token = _latestFcmToken ?? await getToken();
       _latestFcmToken = token;
       if (token != null) await _registerTokenForUser(user.id, token);
     } catch (e) {
       VSPLogger.w('Failed to register FCM token after authentication: $e');
     }
   });

   _tokenRefreshSubscription ??= _firebaseMessaging.onTokenRefresh.listen((newToken) async {
     _latestFcmToken = newToken;
     final user = Supabase.instance.client.auth.currentUser;
     if (user == null) return;
     try {
       await _registerTokenForUser(user.id, newToken);
     } catch (e) {
       VSPLogger.w('Failed to update refreshed FCM token: $e');
     }
   });

   _foregroundMessageSubscription ??= FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
     final userId = Supabase.instance.client.auth.currentUser?.id;
     if (userId == null || !_matchesRecipient(message.data, userId)) return;
     final bookingId = message.data['bookingId']?.toString();
     final type = message.data['type']?.toString();
     if (type == 'chat' && ChatScreen.activeBookingId == bookingId) return;
     if (!await _shouldShowNotification(type) || !_isCurrentUser(userId)) return;
     if (message.notification != null && _claimDelivery(userId, message.data['notification_id'])) {
       await _showLocalNotification(message);
       if (_isCurrentUser(userId)) {
         NotificationUiHelper.showInAppAlert(context: _navigatorKey?.currentContext, message: message);
       }
     }
   });

   _openedMessageSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
     _handleNotificationClick(message.data);
   });

   final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
   if (initialMessage != null) _handleNotificationClick(initialMessage.data);

   const initializationSettings = InitializationSettings(
     android: AndroidInitializationSettings('@mipmap/ic_launcher'),
     iOS: DarwinInitializationSettings(
       requestAlertPermission: true,
       requestBadgePermission: true,
       requestSoundPermission: true,
     ),
   );
   await _localNotifications.initialize(
     initializationSettings,
     onDidReceiveNotificationResponse: (NotificationResponse response) {
       if (response.payload != null) {
         try {
           _handleNotificationClick(jsonDecode(response.payload!) as Map<String, dynamic>);
         } catch (e) {
           VSPLogger.e('Error parsing notification payload', e);
         }
       }
     },
   );

   final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
   if (androidPlugin != null) {
     try {
       final enabled = await androidPlugin.areNotificationsEnabled();
       if (enabled == false) VSPLogger.w('Android notifications are disabled; respecting the OS setting.');
     } catch (e) {
       VSPLogger.w('Could not read Android notification permission state: $e');
     }
     const AndroidNotificationChannel defaultChannel = AndroidNotificationChannel(
       'vsp_default_channel',
       'VSP General Notifications',
       description: 'General booking, match, and challenge alerts',
       importance: Importance.max,
       enableVibration: true,
       playSound: true,
     );
     const AndroidNotificationChannel p2pChannel = AndroidNotificationChannel(
       'vsp_p2p_alerts',
       'VSP P2P Alerts',
       description: 'High-priority notifications for P2P trading',
       importance: Importance.max,
       enableVibration: true,
       playSound: true,
     );
     await androidPlugin.createNotificationChannel(defaultChannel);
     await androidPlugin.createNotificationChannel(p2pChannel);
   }
 }

 Future<void> scheduleMatchReminder({required String bookingId, required String stadiumName, required DateTime matchTime}) async {
   if (kIsWeb) return;
   final prefs = await SharedPreferences.getInstance();
   if (!(prefs.getBool('notif_general') ?? true) || !(prefs.getBool('notif_match_reminders') ?? true)) return;
   final userId = Supabase.instance.client.auth.currentUser?.id;
   if (userId == null) return;
   final reminderTime = matchTime.subtract(const Duration(hours: 2));
   if (reminderTime.isBefore(DateTime.now())) return;
   const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
     'match_reminders', 'Match Reminders',
     channelDescription: 'Reminders sent 2 hours before a match starts',
     importance: Importance.high, priority: Priority.high,
   );
   await _localNotifications.show(
     bookingId.hashCode, 'Match Reminder',
     'Your match at $stadiumName starts in 2 hours! Don\'t forget your gear.',
     const NotificationDetails(android: androidDetails),
     payload: jsonEncode({'type': 'booking', 'bookingId': bookingId, 'recipient_user_id': userId}),
   );
   VSPLogger.i('Scheduled reminder for $bookingId at $reminderTime');
 }

 void _handleNotificationClick(Map<String, dynamic> data) async {
   final context = _navigatorKey?.currentContext;
   if (context == null) return;
   final auth = context.read<AuthProvider>();
   final userId = auth.currentUser?.id;
   if (userId == null) return;
   final type = data['type']?.toString().toLowerCase();
   final assertedRecipient = data['recipient_user_id']?.toString();
   if (assertedRecipient != null && assertedRecipient != userId) return;
   final qualified = assertedRecipient == userId && type != 'subscription';
   final bookingId = qualified ? (data['bookingId'] ?? data['booking_id'])?.toString() : null;
   final teamId = qualified ? (data['teamId'] ?? data['team_id'])?.toString() : null;
   final tournamentId = qualified
       ? (data['tournamentId'] ?? data['tournament_id'] ?? data['championship_id'] ?? data['championshipId'])?.toString()
       : null;
   if (bookingId != null && bookingId.isNotEmpty) {
     if (type == 'chat') {
       await NotificationUiHelper.navigateToChat(context, bookingId);
     } else {
       await NotificationUiHelper.navigateToBooking(
         context,
         bookingId,
         isRescheduleRequest: NotificationUiHelper.isRescheduleRequest(type),
       );
     }
     return;
   }
   if (teamId != null && teamId.isNotEmpty) {
     try { GoRouter.of(context).push('/team/$teamId'); return; } catch (_) {}
   }
    if (tournamentId != null && tournamentId.isNotEmpty) {
      NotificationUiHelper.navigateToChampionship(context, tournamentId);
      return;
    }
    if (qualified && (type == 'payout' || type == 'ledger')) {
      final isOwner = context.read<AuthProvider>().isOwner;
      if (isOwner) {
        NotificationUiHelper.navigateToOwnerLedger(context, useRouter: true);
        return;
      }
    }
   try {
     GoRouter.of(context).push('/notifications');
   } catch (_) {
     Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsCenterScreen()));
   }
 }

 Future<void> _showLocalNotification(RemoteMessage message) async {
   const androidDetails = AndroidNotificationDetails(
     'vsp_default_channel',
     'VSP General Notifications',
     importance: Importance.max,
     priority: Priority.high,
     icon: 'ic_notification',
   );
   const details = NotificationDetails(
     android: androidDetails,
     iOS: DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true),
   );
   await _localNotifications.show(
     message.hashCode,
     'VSP',
     'Open VSP to see your update. افتح VSP لمراجعة التنبيه.',
     details,
     payload: jsonEncode(message.data),
   );
 }

 static Future<void> showBookingConfirmation({required String stadiumName, required DateTime bookingDate, required String timeSlot}) async {
   if (kIsWeb) return;
   final prefs = await SharedPreferences.getInstance();
   if (!(prefs.getBool('notif_general') ?? true) || !(prefs.getBool('notif_cash_bookings') ?? true)) return;
   const androidDetails = AndroidNotificationDetails(
     'booking_channel', 'Booking Notifications',
     importance: Importance.max, priority: Priority.high, icon: 'ic_notification',
   );
   const darwinDetails = DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true);
   const details = NotificationDetails(android: androidDetails, iOS: darwinDetails);
   const title = 'Booking Confirmed!';
   final bodyStr = 'You booked $stadiumName on ${bookingDate.month}/${bookingDate.day} at $timeSlot.';
   await NotificationService()._localNotifications.show(stadiumName.hashCode, title, bodyStr, details);
   final uid = Supabase.instance.client.auth.currentUser?.id;
   if (uid != null) {
     final appNotif = AppNotification(id: '', title: title, body: bodyStr, type: 'info', createdAt: DateTime.now(), isRead: false);
     try { await NotificationRepository().sendNotification(uid, appNotif); }
     catch (e) { VSPLogger.e('Error saving booking confirmation to Supabase', e); }
   }
 }

 Future<bool> _shouldShowNotification(String? type) async {
   final prefs = await SharedPreferences.getInstance();
   final hasOwnerToggles = prefs.containsKey('notif_owner_new_bookings') || prefs.containsKey('notif_owner_payouts');
   return NotificationFilterService.shouldShowNotification(type, isOwner: hasOwnerToggles, prefs: prefs);
 }

 RealtimeChannel? _realtimeNotifChannel;

 void listenToRealtimeNotifications(String userId) {
   stopRealtimeNotificationsListener();
   VSPLogger.i('Subscribing to Supabase Realtime Notifications for user: $userId');
   _realtimeNotifChannel = Supabase.instance.client
       .channel('public:notifications:user_id=eq.$userId')
       .onPostgresChanges(
         event: PostgresChangeEvent.insert,
         schema: 'public',
         table: 'notifications',
         filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
         callback: (payload) async {
           final record = payload.newRecord;
           if (record.isEmpty ||
               record['user_id']?.toString() != userId ||
               !_isCurrentUser(userId) ||
               !await _shouldShowNotification(record['type']?.toString()) ||
               !_isCurrentUser(userId) ||
               !_claimDelivery(userId, record['id'])) {
             return;
           }
           const androidDetails = AndroidNotificationDetails(
             'vsp_default_channel', 'VSP General Notifications',
             importance: Importance.max, priority: Priority.high, icon: 'ic_notification',
             enableVibration: true, playSound: true,
           );
           const details = NotificationDetails(
             android: androidDetails,
             iOS: DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true),
           );
           await _localNotifications.show(
             record['id'].hashCode,
             'VSP',
             'Open VSP to see your update. افتح VSP لمراجعة التنبيه.',
             details,
             payload: jsonEncode({
               'type': record['type']?.toString() ?? 'info',
               'recipient_user_id': userId,
               if (record['booking_id'] != null) 'bookingId': record['booking_id'].toString(),
               if (record['team_id'] != null) 'teamId': record['team_id'].toString(),
               if (record['tournament_id'] != null) 'tournamentId': record['tournament_id'].toString(),
             }),
           );
         },
       );
   _realtimeNotifChannel!.subscribe();
 }

 void stopRealtimeNotificationsListener() {
   if (_realtimeNotifChannel != null) {
     Supabase.instance.client.removeChannel(_realtimeNotifChannel!);
     _realtimeNotifChannel = null;
   }
 }
}
