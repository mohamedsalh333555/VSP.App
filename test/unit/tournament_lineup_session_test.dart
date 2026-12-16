import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/player/widgets/championship_checkout/tournament_lineup_session.dart';

const scope = (captainId: 'captain', teamId: 'team-a', tournamentId: 'cup-a');
TournamentLineupDraft? restore(TournamentLineupSession s, int g, {
  TournamentLineupScope scopeKey = scope,
  List<String> members = const ['captain', 'p1', 'p2'], int max = 4,
}) => s.restore(scopeKey, g, availableMembers: members, maximum: max);

void main() {
  test('a new screen in the same account restores ownership-scoped roster', () {
    final owner = Object();
    String? user = 'captain';
    final callbacks = <void Function()>[];
    final a = TournamentLineupSession.bind(owner, currentAccount: () => user,
        addAuthListener: callbacks.add);
    final gen = a.generation;
    final members = ['captain', 'p1', 'p1'];
    final guests = [' Guest ', 'Guest', '  '];
    a.save(scope, gen, memberIds: members, guests: guests);
    members.clear();
    guests.clear();
    final b = TournamentLineupSession.bind(owner, currentAccount: () => user,
        addAuthListener: callbacks.add);
    expect(identical(a, b), isTrue);
    expect(callbacks, hasLength(1));
    expect(restore(b, gen)?.memberIds, ['captain', 'p1']);
    expect(restore(b, gen)?.guests, ['Guest']);
    expect(() => restore(b, gen)!.guests.clear(), throwsUnsupportedError);
  });

  test('switch and same-account reentry erase old drafts and reject late writes', () {
    final owner = Object();
    String? user = 'captain';
    late void Function() accountChanged;
    final s = TournamentLineupSession.bind(owner, currentAccount: () => user,
        addAuthListener: (fn) => accountChanged = fn);
    final old = s.generation;
    s.save(scope, old, memberIds: ['p1'], guests: ['private guest']);
    user = null;
    accountChanged();
    expect(s.owns(scope, old), isFalse);
    user = 'other';
    accountChanged();
    expect(restore(s, s.generation), isNull);
    user = 'captain';
    accountChanged();
    expect(restore(s, s.generation), isNull);
    s.save(scope, old, memberIds: ['p1'], guests: ['late draft']);
    expect(restore(s, s.generation), isNull);
  });

  test('roster is reconciled against current members and tournament capacity', () {
    final s = TournamentLineupSession()..sync('captain');
    final g = s.generation;
    s.save(scope, g, memberIds: ['removed', 'p1', 'p1', 'p2', 'captain'],
        guests: ['g1', 'g2', 'g3']);
    final a = restore(s, g, members: ['captain', 'p2'], max: 3);
    expect(a?.memberIds, ['captain', 'p2']);
    expect(a?.guests, ['g1']);
    expect(restore(s, g, max: 0)?.memberIds, isEmpty);
    expect(restore(s, g, max: 0)?.guests, isEmpty);
  });

  test('other team, tournament, captain, and authenticator cannot see the draft', () {
    final s = TournamentLineupSession()..sync('captain');
    final g = s.generation;
    s.save(scope, g, memberIds: ['captain'], guests: ['g']);
    expect(restore(s, g, scopeKey: (captainId: 'captain', teamId: 'team-b', tournamentId: 'cup-a')), isNull);
    expect(restore(s, g, scopeKey: (captainId: 'captain', teamId: 'team-a', tournamentId: 'cup-b')), isNull);
    expect(restore(s, g, scopeKey: (captainId: 'another', teamId: 'team-a', tournamentId: 'cup-a')), isNull);
    final fresh = TournamentLineupSession()..sync('captain');
    expect(restore(fresh, fresh.generation), isNull);
  });

  test('discarding a confirmed roster preserves other unfinished drafts', () {
    final s = TournamentLineupSession()..sync('captain');
    final g = s.generation;
    const another = (captainId: 'captain', teamId: 'team-a', tournamentId: 'cup-b');
    s.save(scope, g, memberIds: ['p1'], guests: []);
    s.save(another, g, memberIds: ['p2'], guests: []);
    s.forget(scope, g);
    expect(restore(s, g), isNull);
    expect(restore(s, g, scopeKey: another)?.memberIds, ['captain', 'p2']);
  });
}
