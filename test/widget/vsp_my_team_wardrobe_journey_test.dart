import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/models/user_model.dart';
import 'package:vsp_application/core/providers/auth_provider.dart';
import 'package:vsp_application/core/repositories/gamification_repository.dart';
import 'package:vsp_application/core/repositories/player_avatar_repository.dart';
import 'package:vsp_application/core/repositories/team_repository.dart';
import 'package:vsp_application/core/repositories/team/team_consent_workflow.dart';
import 'package:vsp_application/core/repositories/user_repository.dart';
import 'package:vsp_application/core/theme/app_theme.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/features/player/screens/profile_subscreens/my_team_screen.dart';
import 'package:vsp_application/features/player/widgets/my_team/staging_character_preview.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/vsp_compact_section.dart';

import 'vsp_journey_capture.dart';

User _identity(String id) => User(
  id: id,
  aud: 'authenticated',
  appMetadata: const {},
  userMetadata: const {},
  createdAt: '2000-01-01',
);

class _FixturePlayerNotifier extends ChangeNotifier implements AuthProvider {
  _FixturePlayerNotifier(this.currentUser);
  @override
  final User currentUser;
  @override
  UserModel get userModel => _profile(currentUser.id);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserModel _profile(String id) => UserModel(
  uid: id,
  email: '$id@example.invalid',
  role: 'player',
  name: 'Fixture $id',
  position: 'ST',
);

class _FixtureTeam extends TeamRepository {
  final invitations = Completer<List<TeamMembershipInvitation>>();
  final updates = <Map<String, dynamic>>[];

  @override
  Future<bool> updateTeam(String teamId, Map<String, dynamic> data) async {
    expect(teamId, team.id);
    updates.add(Map.of(data));
    return true;
  }

  @override
  Future<List<TeamMembershipInvitation>> getPendingTeamInvitations(
    String userId,
  ) => invitations.future;

  final team = Team(
    id: 'fictional-team',
    name: 'Aswan Fixture Five',
    captainId: 'captain-fixture',
    captainName: 'Fixture Captain',
    captainImageUrl: '',
    date: '',
    stadium: '',
    pricePerPerson: 0,
    currentPlayers: 5,
    maxPlayers: 12,
    memberUids: const [
      'captain-fixture',
      'member-fixture',
      'mate-2',
      'mate-3',
      'mate-4',
    ],
    wins: 2,
    governorate: 'Aswan',
  );
  @override
  Future<List<Team>> getUserTeams(String userId) async => [team];
  @override
  Stream<List<Map<String, dynamic>>> streamTeam(String teamId) =>
      const Stream.empty();
  @override
  Stream<List<Map<String, dynamic>>> streamUserMembership(String userId) =>
      const Stream.empty();
}

class _FixtureRoster extends UserRepository {
  @override
  Future<List<UserModel>> getUsersByIds(List<String> ids) async =>
      ids.map(_profile).toList();
}

class _FixtureSeason extends Fake implements GamificationRepository {
  _FixtureSeason(this.isCaptain);
  final bool isCaptain;
  @override
  Future<TeamGamificationProfile?> getTeamGamificationProfile(
    String teamId,
  ) async => TeamGamificationProfile.fromJson({
    'is_member': true,
    'is_captain': isCaptain,
    'progress': {'season_xp': 1600, 'current_shield': 'gold'},
    'monthly_ranking': {'rank': 4, 'ranking_points': 120},
  });
}

class _FixtureAuth extends Fake implements GoTrueClient {
  _FixtureAuth(this.currentUser);
  @override
  final User currentUser;
}

class _FixtureAvatarClient extends Fake implements SupabaseClient {
  _FixtureAvatarClient(User user, this.readOnlyClient)
    : auth = _FixtureAuth(user);
  final SupabaseClient readOnlyClient;
  @override
  final GoTrueClient auth;
  @override
  SupabaseQueryBuilder from(String table) => readOnlyClient.from(table);
  @override
  PostgrestFilterBuilder<T> rpc<T>(
    String fn, {
    Map<String, dynamic>? params,
    get = false,
  }) => readOnlyClient.rpc<T>(fn, params: params, get: get);
}

void main() {
  setUpAll(loadJourneyFonts);

  for (final (locale, isCaptain) in const [
    (Locale('ar'), true),
    (Locale('ar'), false),
    (Locale('en'), true),
    (Locale('en'), false),
  ]) {
    testWidgets(
      'Loaded My Team, wardrobe and role controls: $locale captain=$isCaptain',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final user = _identity(
          isCaptain ? 'captain-fixture' : 'member-fixture',
        );
        final auth = _FixturePlayerNotifier(user);
        addTearDown(auth.dispose);
        final requests = <String>[];
        final client = (await tester.runAsync(
          () async => SupabaseClient(
            'https://avatar-fixture.invalid',
            'fixture-not-a-service-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
            httpClient: MockClient((request) async {
              expect(request.url.host, 'avatar-fixture.invalid');
              final path = request.url.path;
              requests.add(path);
              const jsonHeaders = {'content-type': 'application/json'};
              switch (path) {
                case '/rest/v1/rpc/get_team_avatar_kit':
                  expect(jsonDecode(request.body), {
                    'p_team_id': 'fictional-team',
                  });
                  return http.Response(
                    '1',
                    200,
                    headers: jsonHeaders,
                    request: request,
                  );
                case '/rest/v1/player_avatar_configs':
                  expect(request.method, 'GET');
                  expect(
                    request.url.queryParameters['user_id'],
                    'eq.${user.id}',
                  );
                  return http.Response(
                    jsonEncode([
                      {
                        'configuration':
                            PlayerAvatarRepository.defaultConfiguration,
                      },
                    ]),
                    200,
                    headers: jsonHeaders,
                    request: request,
                  );
                case '/rest/v1/player_avatar_match_rewards':
                  return http.Response(
                    '[]',
                    200,
                    headers: {...jsonHeaders, 'content-range': '*/0'},
                    request: request,
                  );
                default:
                  fail('Unexpected fixture request: $path');
              }
            }),
          ),
        ))!;
        addTearDown(() => tester.runAsync(client.dispose));
        final captureKey = GlobalKey();
        final teamFixture = _FixtureTeam();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              Provider<TeamRepository>.value(value: teamFixture),
              Provider<UserRepository>(create: (_) => _FixtureRoster()),
              Provider<GamificationRepository>(
                create: (_) => _FixtureSeason(isCaptain),
              ),
              Provider<SupabaseClient>.value(
                value: _FixtureAvatarClient(user, client),
              ),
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
              home: const MyTeamScreen(),
            ),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pumpAndSettle();
        final title = find.text('Aswan Fixture Five');
        expect(title, findsOneWidget);
        final wardrobe = find.byKey(const ValueKey('open-my-character'));
        final titleFrame = tester.getRect(title);
        final wardrobeFrame = tester.getRect(wardrobe);
        teamFixture.invitations.complete([
          TeamMembershipInvitation(
            id: 'fixture-invite',
            teamName: 'Fixture invitation',
            expiresAt: DateTime.utc(2099, 1, 1),
          ),
        ]);
        await tester.pumpAndSettle();
        expect(tester.getRect(title), titleFrame);
        expect(tester.getRect(wardrobe), wardrobeFrame);
        final invite = find.text(
          locale.languageCode == 'ar' ? 'قبول الدعوة' : 'Accept invitation',
        );
        await tester.ensureVisible(invite);
        await tester.pumpAndSettle();
        expect(invite.hitTestable(), findsOneWidget);
        await tester.ensureVisible(wardrobe);
        await tester.pumpAndSettle();
        await captureJourney(
          tester,
          captureKey,
          'team-wardrobe-entry-$locale-captain-$isCaptain',
        );
        await tester.tap(wardrobe);
        await tester.pumpAndSettle();
        expect(find.byType(StagingCharacterPreview), findsOneWidget);
        expect(requests, contains('/rest/v1/player_avatar_configs'));
        expect(
          find.text(
            locale.languageCode == 'ar'
                ? 'تعذّر تحميل شخصيتك. دي معاينة من غير حفظ.'
                : 'Could not load your character. Preview only.',
          ),
          findsNothing,
        );
        await captureJourney(
          tester,
          captureKey,
          'team-personal-wardrobe-$locale-captain-$isCaptain',
        );
        final nav = tester.state<NavigatorState>(find.byType(Navigator));
        nav.pop();
        await tester.pumpAndSettle();
        final ar = locale.languageCode == 'ar';
        final rosterLabel = find.text(ar ? 'أعضاء الفريق' : 'Team roster');
        await tester.ensureVisible(rosterLabel);
        await tester.pumpAndSettle();
        expect(rosterLabel, findsOneWidget);
        final roster = find.ancestor(
          of: rosterLabel,
          matching: find.byType(VspCompactSection),
        );
        expect(
          find.descendant(of: roster, matching: find.text('5 / 12')),
          findsOneWidget,
        );
        if (find.text('Fixture mate-2').evaluate().isEmpty) {
          await tester.tap(rosterLabel);
          await tester.pumpAndSettle();
        }
        final memberName = find.text('Fixture mate-2');
        expect(memberName, findsOneWidget);
        final nameStyle = tester.widget<Text>(memberName).style;
        final captainBadge = tester
            .widget<Text>(find.text(ar ? 'كابتن الفريق' : 'Captain'))
            .style;
        expect(nameStyle?.fontSize, greaterThan(captainBadge!.fontSize!));
        expect(find.byIcon(Icons.remove_circle_outline), findsNothing);
        expect(
          find.byTooltip(ar ? 'إزالة اللاعب' : 'Remove player'),
          findsNothing,
        );
        expect(find.text(ar ? 'إضافة عضو' : 'Add Member'), findsNothing);
        expect(
          find.text(ar ? 'دعوة لاعبين' : 'Invite players'),
          isCaptain ? findsOneWidget : findsNothing,
        );
        final edit = find.text(
          isCaptain
              ? (ar ? 'إدارة الفريق' : 'Manage team')
              : (ar ? 'خيارات العضوية' : 'Membership options'),
        );
        await tester.ensureVisible(edit);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pumpAndSettle();
        final kit = find.byKey(const ValueKey('team-kit-preview-1'));
        expect(kit, isCaptain ? findsOneWidget : findsNothing);
        if (isCaptain) {
          final differentKit = find.byKey(const ValueKey('team-kit-preview-0'));
          await tester.ensureVisible(differentKit);
          await tester.tap(differentKit);
          await tester.pumpAndSettle();
          expect(
            find.text(ar ? 'طبّق الطقم على الفريق' : 'Apply kit to team'),
            findsOneWidget,
          );
        } else {
          expect(
            find.text(ar ? 'خيارات المغادرة' : 'Leaving the team'),
            findsOneWidget,
          );
        }
        await captureJourney(
          tester,
          captureKey,
          'team-role-controls-$locale-captain-$isCaptain',
        );
        if (isCaptain) {
          final l10n = AppLocalizations.of(
            tester.element(find.byType(MyTeamScreen)),
          )!;
          final teamNameField = find.byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.controller?.text == 'Aswan Fixture Five',
          );
          await tester.ensureVisible(teamNameField);
          await tester.enterText(teamNameField, 'Aswan Fixture Updated');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          final save = find.text(l10n.saveChanges);
          await tester.ensureVisible(save);
          await tester.pumpAndSettle();
          await tester.tap(save);
          await tester.pumpAndSettle();
          expect(teamFixture.updates, hasLength(1));
          final message = find.text(l10n.teamUpdatedSuccess);
          final snack = find.ancestor(
            of: message,
            matching: find.byType(SnackBar),
          );
          expect(snack, findsOneWidget);
          expect(
            tester.widget<SnackBar>(snack).backgroundColor,
            VSPColors.accent,
          );
          expect(tester.widget<Text>(message).style?.color, Colors.black);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
