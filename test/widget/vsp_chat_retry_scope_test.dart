import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/chat_model.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/chat_repository.dart';
import 'package:vsp_application/features/player/screens/chat_screen.dart';
import 'package:vsp_application/l10n/app_localizations.dart';

class _Auth extends ChangeNotifier implements AuthProvider {
  String id = 'chat-person-1';

  @override
  User get currentUser => User(
    id: id,
    aud: 'authenticated',
    appMetadata: const {},
    userMetadata: const {},
    createdAt: '2026-01-01',
  );

  @override
  UserModel get userModel => UserModel(
    uid: id,
    email: 'chat@example.invalid',
    name: 'Only a fixture',
    role: 'player',
  );

  void switchAccount() {
    id = 'chat-person-2';
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeChat extends Fake implements ChatRepository {
  bool writable = true;
  bool checkFails = false;
  Future<Map<String, dynamic>> Function(ChatMessage)? answer;
  final attempts = <ChatMessage>[];

  @override
  Future<bool> canWriteConversation(String conversationId) async {
    if (checkFails) throw StateError('fixture unavailable');
    return writable;
  }

  @override
  Stream<List<ChatMessage>> getChatMessages(
    String conversationId, {
    String? currentUserId,
  }) {
    expect(currentUserId, 'chat-person-1');
    return Stream.value([
      ChatMessage(
        id: 'original',
        senderId: 'other',
        senderName: 'Fixture',
        text: 'Original synthetic thread',
        timestamp: DateTime(2026),
      ),
    ]);
  }

  @override
  Future<void> markMessagesAsRead(String conversationId, String userId) async {
    expect(userId, 'chat-person-1');
  }

  @override
  Future<Map<String, dynamic>> sendMessage(
    String conversationId,
    ChatMessage message,
  ) {
    expect(conversationId, 'fixture-chat');
    expect(message.senderId, 'chat-person-1');
    attempts.add(message);
    return answer!(message);
  }
}

Widget _harness(_Auth auth, _FakeChat repo, String lang) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      Provider<ChatRepository>.value(value: repo),
    ],
    child: MaterialApp(
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const ChatScreen.conversation(
        conversationId: 'fixture-chat',
        title: 'Fixture',
      ),
    ),
  );
}

void main() {
  for (final lang in ['ar', 'en']) {
    testWidgets(
      'lost acknowledgment keeps draft and the same retry id: $lang',
      (tester) async {
        final auth = _Auth();
        final chat = _FakeChat();
        addTearDown(auth.dispose);
        chat.answer = (message) async {
          if (chat.attempts.length == 1) return {'success': false};
          return {'success': true, 'message_id': 'canonical-message'};
        };
        await tester.pumpWidget(_harness(auth, chat, lang));
        await tester.pumpAndSettle();
        final field = find.byType(TextField);
        final send = find.byKey(const ValueKey('chat-send'));
        await tester.enterText(field, 'A message in the failed attempt');
        await tester.tap(send);
        await tester.pumpAndSettle();
        expect(find.text('A message in the failed attempt'), findsOneWidget);
        final retry = find.text(
          lang == 'ar'
              ? 'الإرسال مش مؤكد. جرّب تاني'
              : 'Delivery not confirmed. Try again',
        );
        expect(retry, findsOneWidget);
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(chat.attempts.length, 2);
        expect(chat.attempts.first.id, isNotEmpty);
        expect(chat.attempts.last.id, chat.attempts.first.id);
        expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      },
    );
  }

  testWidgets(
    'policy connection failure and read-only are not the same state',
    (tester) async {
      final auth = _Auth();
      final chat = _FakeChat()..checkFails = true;
      addTearDown(auth.dispose);
      await tester.pumpWidget(_harness(auth, chat, 'en'));
      await tester.pumpAndSettle();
      final retry = find.text('Could not check messaging. Try again');
      expect(retry, findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      chat.checkFails = false;
      chat.writable = false;
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.textContaining('Messaging is closed'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(chat.attempts, isEmpty);
    },
  );

  testWidgets(
    'account switch removes the thread and ignores a stale acknowledgement',
    (tester) async {
      final auth = _Auth();
      final ack = Completer<Map<String, dynamic>>();
      final chat = _FakeChat()..answer = (_) => ack.future;
      addTearDown(auth.dispose);
      await tester.pumpWidget(_harness(auth, chat, 'en'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'Never show this to the next account',
      );
      await tester.tap(find.byKey(const ValueKey('chat-send')));
      await tester.pump();
      auth.switchAccount();
      ack.complete({'success': true, 'message_id': 'older-ack'});
      await tester.pumpAndSettle();
      expect(find.text('Original synthetic thread'), findsNothing);
      expect(find.text('Never show this to the next account'), findsNothing);
      expect(find.text('Conversation unavailable'), findsOneWidget);
      expect(chat.attempts, hasLength(1));
    },
  );
}
