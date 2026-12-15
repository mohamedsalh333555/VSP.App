import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/chat_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/chat_repository.dart';
import 'package:vsp_application/core/repositories/user_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/features/owner/screens/owner_inbox_screen.dart';
import 'package:vsp_application/features/player/screens/chat_screen.dart';
import 'package:vsp_application/features/player/widgets/chat/chat_input_bar.dart';
import 'package:vsp_application/features/player/widgets/chat/chat_system_banner.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

import 'vsp_journey_capture.dart';

class _ChatOwner extends ChangeNotifier implements AuthProvider {
  @override
  final currentUser = const User(
    id: 'owner-inbox-fixture',
    aud: 'authenticated',
    appMetadata: {},
    userMetadata: {},
    createdAt: '2000-01-01',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PublicChatUsers extends UserRepository {
  @override
  Future<List<Map<String, dynamic>>> getUserSummariesByIds(
    List<String> ids,
  ) async {
    expect(ids, ['player-inbox-fixture']);
    return [
      {'id': 'player-inbox-fixture', 'name': 'Fixture Player With A Long Name'},
    ];
  }
}

class _InboxRows extends Fake implements ChatRepository {
  int openLists = 0;
  int markRead = 0;
  static const message =
      'This is a synthetic reminder about the pitch booking.';

  @override
  Stream<List<Map<String, dynamic>>> streamUserConversations(String userId) {
    expect(userId, 'owner-inbox-fixture');
    openLists++;
    return Stream.value([
      {
        'id': 'conversation-fixture',
        'participant_ids': ['owner-inbox-fixture', 'player-inbox-fixture'],
        'last_message': message,
        'last_message_time': DateTime.now().toIso8601String(),
        'unread_counts': {'owner-inbox-fixture': 105},
      },
    ]);
  }

  @override
  Future<bool> canWriteConversation(String conversationId) async {
    expect(conversationId, 'conversation-fixture');
    return false;
  }

  @override
  Stream<List<ChatMessage>> getChatMessages(
    String conversationId, {
    String? currentUserId,
  }) {
    expect(conversationId, 'conversation-fixture');
    expect(currentUserId, 'owner-inbox-fixture');
    return Stream.value([
      ChatMessage(
        id: 'message-fixture',
        senderId: 'player-inbox-fixture',
        senderName: 'Fixture Player With A Long Name',
        text: message,
        timestamp: DateTime.now(),
      ),
    ]);
  }

  @override
  Future<void> markMessagesAsRead(String conversationId, String userId) async {
    expect(conversationId, 'conversation-fixture');
    expect(userId, 'owner-inbox-fixture');
    markRead++;
  }

  @override
  Future<Map<String, dynamic>> sendMessage(
    String conversationId,
    ChatMessage message,
  ) async {
    fail('Do not send a message in this visual fixture.');
  }
}

void main() {
  setUpAll(loadJourneyFonts);
  for (final locale in const [Locale('ar'), Locale('en')]) {
    testWidgets(
      'Owner inbox opens existing read-only conversation and returns: $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final auth = _ChatOwner();
        addTearDown(auth.dispose);
        final rows = _InboxRows();
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              Provider<ChatRepository>.value(value: rows),
              Provider<UserRepository>(create: (_) => _PublicChatUsers()),
            ],
            child: MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: RepaintBoundary(key: captureKey, child: child!),
              ),
              home: const OwnerInboxScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(rows.openLists, 1);
        expect(find.text('105'), findsOneWidget);
        final title = find.text('Fixture Player With A Long Name');
        expect(title, findsOneWidget);
        await captureJourney(tester, captureKey, 'owner-inbox-loaded-$locale');
        await tester.tap(title);
        await tester.pumpAndSettle();
        final conversation = find.byType(ChatScreen);
        expect(conversation, findsOneWidget);
        expect(find.byType(ChatSystemBanner), findsNothing);
        expect(rows.markRead, 1);
        expect(find.text(_InboxRows.message), findsOneWidget);
        expect(
          tester.widget<ChatInputBar>(find.byType(ChatInputBar)).canSend,
          isFalse,
        );
        expect(find.byType(TextField), findsNothing);
        await captureJourney(
          tester,
          captureKey,
          'owner-inbox-closed-conversation-$locale',
        );
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        expect(find.byType(OwnerInboxScreen), findsOneWidget);
        expect(rows.openLists, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
