import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/notification_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/features/owner/widgets/owner_notification_button.dart';
import 'package:vsp_application/features/player/screens/notifications_center_screen.dart';
import 'package:vsp_application/features/player/widgets/home/home_feed_sections.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _FixtureIdentity extends ChangeNotifier implements AuthProvider {
  _FixtureIdentity(this.isOwner);

  @override
  final bool isOwner;

  @override
  final currentUser = const User(
    id: 'notification-fixture',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2000-01-01',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureInbox extends NotificationRepository {
  final rows = StreamController<List<AppNotification>>();
  int markAllCalls = 0;
  static const headline = 'Fixture match reminder';
  static const message =
      'Your fixture team has an upcoming match booked for this evening.';
  List<AppNotification> data(bool read) => [
    AppNotification(
      id: 'notice-fixture',
      title: headline,
      body: message,
      type: 'info',
      isRead: read,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
  ];

  @override
  Stream<int> getUnreadNotificationCount(String userId) {
    expect(userId, 'notification-fixture');
    return Stream.value(1);
  }

  @override
  Stream<List<AppNotification>> getUserNotifications(
    String userId, {
    int limit = 50,
  }) {
    expect(userId, 'notification-fixture');
    rows.add(data(false));
    return rows.stream;
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    expect(userId, 'notification-fixture');
    markAllCalls++;
    rows.add(data(true));
  }

  @override
  Future<void> markNotificationAsRead(
    String userId,
    String notificationId,
  ) async {
    fail('Already-read notification should not be written again');
  }
}

void main() {
  setUpAll(loadJourneyFonts);

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final isOwner in [false, true]) {
      testWidgets(
        'Notification badge, mark read, announcement and back: $locale owner=$isOwner',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 640);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final auth = _FixtureIdentity(isOwner);
          addTearDown(auth.dispose);
          final inbox = _FixtureInbox();
          addTearDown(inbox.rows.close);
          final captureKey = GlobalKey();
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                Provider<NotificationRepository>.value(value: inbox),
              ],
              child: MaterialApp(
                theme: AppTheme.darkTheme,
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.6)),
                  child: RepaintBoundary(key: captureKey, child: child!),
                ),
                home: Scaffold(
                  body: isOwner
                      ? const OwnerNotificationButton(
                          userId: 'notification-fixture',
                        )
                      : const HomeNotificationBadge(
                          userId: 'notification-fixture',
                        ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byType(IconButton));
          await tester.pumpAndSettle();
          final screen = find.byType(NotificationsCenterScreen);
          final labels = AppLocalizations.of(tester.element(screen))!;
          final heading = find.text(labels.notifications);
          expect(
            tester.renderObject<RenderParagraph>(heading).didExceedMaxLines,
            isFalse,
          );
          final unread = find.byIcon(Icons.circle);
          expect(unread, findsOneWidget);
          await captureJourney(
            tester,
            captureKey,
            'notification-center-$locale-owner-$isOwner',
          );
          await tester.tap(find.text(labels.markAll));
          await tester.pumpAndSettle();
          expect(inbox.markAllCalls, 1);
          expect(unread, findsNothing);
          await tester.tap(find.text(_FixtureInbox.headline));
          await tester.pumpAndSettle();
          final dialog = find.byType(AlertDialog);
          expect(dialog, findsOneWidget);
          expect(
            find.descendant(
              of: dialog,
              matching: find.text(_FixtureInbox.message),
            ),
            findsOneWidget,
          );
          await captureJourney(
            tester,
            captureKey,
            'notification-announcement-$locale-owner-$isOwner',
          );
          final navigator = tester.state<NavigatorState>(
            find.byType(Navigator),
          );
          navigator.pop();
          await tester.pumpAndSettle();
          navigator.pop();
          await tester.pumpAndSettle();
          expect(screen, findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
