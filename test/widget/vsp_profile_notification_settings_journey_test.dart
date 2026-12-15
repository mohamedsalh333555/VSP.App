import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/providers/language_provider.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/owner/screens/owner_profile_screen.dart';
import 'package:vsp_application/features/player/screens/profile_screen.dart';
import 'package:vsp_application/features/player/screens/profile_subscreens/notifications_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _SettingsIdentity extends ChangeNotifier implements AuthProvider {
  _SettingsIdentity({required this.isOwner});

  @override
  final bool isOwner;

  @override
  Null get currentUser => null;

  @override
  UserModel get userModel => UserModel(
    uid: 'preferences-fixture',
    name: 'Fixture Account',
    email: 'preferences@example.invalid',
    position: isOwner ? null : 'ST',
    governorate: 'Aswan',
    role: isOwner ? 'owner' : 'player',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final owner in [false, true]) {
      testWidgets(
        'Profile opens role-specific notification settings and remembers toggles: $locale owner=$owner',
        (tester) async {
          SharedPreferences.setMockInitialValues({
            'selected_language': locale.languageCode,
          });
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 640);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final auth = _SettingsIdentity(isOwner: owner);
          final language = LanguageProvider();
          addTearDown(auth.dispose);
          addTearDown(language.dispose);
          final captureKey = GlobalKey();
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<LanguageProvider>.value(value: language),
              ],
              child: MaterialApp(
                locale: locale,
                theme: AppTheme.darkTheme,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.6)),
                  child: RepaintBoundary(key: captureKey, child: child!),
                ),
                home: owner
                    ? const OwnerProfileScreen()
                    : const ProfileScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final profile = find.byType(
            owner ? OwnerProfileScreen : ProfileScreen,
          );
          final labels = AppLocalizations.of(tester.element(profile))!;
          final settingsLabel = owner
              ? labels.profileNotificationsLabel
              : labels.notifications;
          final ar = locale.languageCode == 'ar';

          Future<void> openSettings() async {
            final menu = find.text(settingsLabel);
            await tester.ensureVisible(menu);
            await tester.tap(menu);
            await tester.pumpAndSettle();
          }

          await openSettings();
          final settings = find.byType(NotificationsScreen);
          expect(settings, findsOneWidget);
          final toggleLabel = find.text(
            owner
                ? (ar ? 'الحجوزات والطلبات الجديدة' : 'New Bookings & Requests')
                : (ar
                      ? 'تذكيرات المباريات (قبل ساعتين)'
                      : 'Match Reminders (2 Hours Before)'),
          );
          await tester.ensureVisible(toggleLabel);
          await tester.pumpAndSettle();
          final row = find
              .ancestor(of: toggleLabel, matching: find.byType(Row))
              .first;
          final target = find.descendant(
            of: row,
            matching: find.byType(Switch),
          );
          expect(tester.widget<Switch>(target).value, isTrue);
          expect(
            tester.renderObject<RenderParagraph>(toggleLabel).didExceedMaxLines,
            isFalse,
          );
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(tester.widget<Switch>(target).value, isFalse);
          expect(
            (await SharedPreferences.getInstance()).getBool(
              owner ? 'notif_owner_new_bookings' : 'notif_match_reminders',
            ),
            isFalse,
          );
          await captureJourney(
            tester,
            captureKey,
            'profile-notification-settings-$locale-owner-$owner',
          );

          tester.state<NavigatorState>(find.byType(Navigator)).pop();
          await tester.pumpAndSettle();
          expect(profile, findsOneWidget);
          await openSettings();
          expect(tester.widget<Switch>(target).value, isFalse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
